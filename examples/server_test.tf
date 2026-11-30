resource "proxmox_virtual_environment_vm" "test01" {
  name      = "srv-test01"
  node_name = "pve2"
  vm_id     = 201
  tags      = ["terraform", "ubuntu"]

  protection = "false"

  agent {
    enabled = false
  }

  memory {
    dedicated = 4096
    #floating  = 2048 # set equal to dedicated to enable ballooning
  }

  disk {
    datastore_id = "ceph-pool-nvme"
    #import_from  = proxmox_virtual_environment_download_file.latest_ubuntu_22_jammy_qcow2_img.id
    interface    = "scsi0"
    size = "15"
  }

  network_device {
    bridge      = "vmbr0"
    mac_address = "44:1A:90:C3:C8:B2"
  }

  clone {
    vm_id = 901
  }

  initialization {
    # uncomment and specify the datastore for cloud-init disk if default `local-lvm` is not available
    datastore_id = "ceph-pool-nvme"

    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }
  }

}