# INFO: Main resources

# INFO: Define Proxmox VM's

resource "proxmox_virtual_environment_vm" "this" {
  name      = var.name
  node_name = var.node_name
  vm_id     = var.vm_id
  pool_id   = var.pool_id
  tags      = ["terraform", "ubuntu"]

  protection = false

  agent {
    enabled = true

    wait_for_ip {
      disabled = true
    }
  }

  clone {
    vm_id = var.template_id
  }

  cpu {
    cores = var.cpu
  }

  memory {
    dedicated = var.memory
  }

  disk {
    datastore_id = "ceph-pool-nvme"
    interface    = "scsi0"
    size         = var.disk_size
  }

  network_device {
    bridge      = "vmbr0"
    mac_address = var.mac_address
  }

  initialization {

    datastore_id = "ceph-pool-nvme"

    ip_config {
      ipv4 {
        address = var.ipv4_address
        gateway = var.ipv4_gateway
      }
    }

    user_account {
      username = "svc-automation"

      keys = [
        local.ssh_public_key
      ]
    }

  }

  # NOTE: Prevent VM's from being rebuilt at their designated nodes (node_name = "pve1") every time when terraform re-runs
  lifecycle {
    ignore_changes = [
      node_name
    ]
  }

}

# INFO: Add Proxmox VM's to HA

resource "proxmox_haresource" "this" {
  count = var.ha_enabled ? 1 : 0

  resource_id    = "vm:${proxmox_virtual_environment_vm.this.id}"
  state          = "started"
  comment        = "Managed by Terraform"
  failback       = true
  auto_rebalance = true
}

# INFO: Bootstrap

# NOTE: Ensure `~/.ssh/id_homelab` private key present on the server running terraform or in the vault. Publik key allowing connectivity being injected during Intialization (see `proxmox_virtual_environment_vm.this`)

resource "null_resource" "bootstrap" {

  triggers = {
    vm_id = proxmox_virtual_environment_vm.this.id
  }

  depends_on = [
    proxmox_virtual_environment_vm.this
  ]

  connection {
    type        = "ssh"
    user        = "svc-automation"
    private_key = file(pathexpand("~/.ssh/id_homelab"))

    host    = split("/", var.ipv4_address)[0] # NOTE: Converts `192.168.1.150/24` into `192.168.1.150`
    timeout = "5m"
  }

  provisioner "remote-exec" {
    inline = [
      "curl -fsSL https://raw.githubusercontent.com/rtdevx-homelab/iac-ansible-pull/main/scripts/bootstrap.sh | sudo bash"
    ]
  }
}