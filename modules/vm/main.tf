resource "proxmox_virtual_environment_vm" "this" {
  name      = var.name
  node_name = var.node_name
  vm_id     = var.vm_id

  protection = false

  agent {
    enabled = false
  }

  clone {
    vm_id = var.template_id
  }

  disk {
    datastore_id = "ceph-pool-nvme"    
    interface    = "scsi0"
    size = var.disk_size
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
  }  

}

resource "proxmox_haresource" "this" {
  count = var.ha_enabled ? 1 : 0

  resource_id    = "vm:${proxmox_virtual_environment_vm.this.id}"
  state          = "started"
  comment        = "Managed by Terraform"
  failback       = true
  auto_rebalance = true
}