# INFO: Local Configurations

# INFO: VM Related Configurations

locals {

  # NOTE:Define Docker Swarm Managers
  srv_swarm_manager = {
    "srv-swrm-mgr1" = {
      name         = "srv-swrm-mgr1"
      vm_id        = "201"
      ipv4_address = "192.168.20.51/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "44:1A:90:C3:C8:B3"

      cpu       = 2
      memory    = 4096
      disk_size = 20

    }
    "srv-swrm-mgr2" = {
      name         = "srv-swrm-mgr2"
      vm_id        = 202
      ipv4_address = "192.168.20.52/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "D8:6D:FD:16:F2:17"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
    "srv-swrm-mgr3" = {
      name         = "srv-swrm-mgr3"
      vm_id        = 203
      ipv4_address = "192.168.20.53/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "2E:7D:64:12:7C:4A"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
  }

  # NOTE: Define Docker Swarm Managers  
  srv_swarm_nodes = {
    "srv-swrm-node1" = {
      name         = "srv-swrm-node1"
      vm_id        = 205
      ipv4_address = "192.168.20.61/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "4E:60:C3:70:6A:1B"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
    "srv-swrm-node2" = {
      name         = "srv-swrm-node2"
      vm_id        = "206"
      ipv4_address = "192.168.20.62/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "C6:A0:52:28:63:30"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
    "srv-swrm-node3" = {
      name         = "srv-swrm-node3"
      vm_id        = 207
      ipv4_address = "192.168.20.63/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "DE:09:35:FD:9A:9D"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
  }

  # NOTE: Define Ansible Servers  
  srv_ansible = {
    "srv-ansible1" = {
      name         = "srv-ansible1"
      vm_id        = 210
      ipv4_address = "192.168.20.71/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "3A:70:C8:AD:C6:13"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
    "srv-ansible2" = {
      name         = "srv-ansible2"
      vm_id        = 211
      ipv4_address = "192.168.20.72/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "EE:9C:5C:BD:E1:F3"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
  }

  # NOTE: Define GitHub Actions Runners Servers  
  srv_ghactions = {
    "srv-ghactions1" = {
      name         = "srv-ghactions1"
      vm_id        = 215
      ipv4_address = "192.168.20.81/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "2E:A0:EB:95:D3:5F"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
    "srv-ghactions2" = {
      name         = "srv-ghactions2"
      vm_id        = 216
      ipv4_address = "192.168.20.82/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "AA:1E:86:B1:8A:AF"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
  }

  # NOTE: Define Test Servers  
  srv_test = {
    "srv-test1" = {
      name         = "srv-test1"
      vm_id        = 221
      ipv4_address = "192.168.20.181/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "2E:A0:EB:95:D3:5F"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
    "srv-test2" = {
      name         = "srv-test2"
      vm_id        = 222
      ipv4_address = "192.168.20.182/23"
      ipv4_gateway = "192.168.20.1"
      mac_address  = "26:6F:D1:C2:74:C1"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
  }

}

# INFO: Define Proxmox Resource Pools

locals {

  terraform_swarm_pool     = proxmox_virtual_environment_pool.terraform_swarm.pool_id
  terraform_ansible_pool   = proxmox_virtual_environment_pool.terraform_ansible.pool_id
  terraform_ghactions_pool = proxmox_virtual_environment_pool.terraform_ghactions.pool_id
  terraform_test_pool      = proxmox_virtual_environment_pool.terraform_test.pool_id

}
