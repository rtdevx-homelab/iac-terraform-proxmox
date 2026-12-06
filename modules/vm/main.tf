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
    enabled = false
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
        address = "dhcp"
      }
    }

    user_account {
      username = "svc-automation"

      keys = [
        local.ssh_public_key
      ]
    }
    user_data_file_id = proxmox_virtual_environment_file.bootstrap.id
  }

  # NOTE: Prevent VM's from being rebuilt at their designated nodes (node_name = "pve1") every time when terraform re-runs
  lifecycle {
    ignore_changes = [
      node_name
    ]
  }  

}