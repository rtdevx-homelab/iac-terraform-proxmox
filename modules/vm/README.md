# Using the module

File: providers.tf

```HCL
# INFO: Required Providers

terraform {

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.80"
    }

    time = {
      source = "hashicorp/time"
    }

  }
}

provider "proxmox" {
  endpoint  = var.proxmox_api_url
  api_token = var.proxmox_api_token

  insecure = true
}
```

File: terraform.tf

```HCL
# INFO: Version of terraform

terraform {
  required_version = ">= 1.12"
}
```

File: locals.tf

```HCL
# INFO: Local Configurations

# INFO: VM Related Configurations

locals {

  # INFO: Define Docker Swarm Managers
  srv_swarm_manager = {
    "srv-swrm-mgr1" = {
      name        = "srv-swrm-mgr1"
      vm_id       = "201"
      mac_address = "44:1A:90:C3:C8:B3"

      cpu       = 2
      memory    = 4096
      disk_size = 20

    }
    "srv-swrm-mgr2" = {
      name        = "srv-swrm-mgr2"
      vm_id       = 202
      mac_address = "D8:6D:FD:16:F2:17"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
    "srv-swrm-mgr3" = {
      name        = "srv-swrm-mgr3"
      vm_id       = 203
      mac_address = "2E:7D:64:12:7C:4A"

      cpu       = 2
      memory    = 4096
      disk_size = 20
    }
  }
}

# INFO: Define Proxmox Resource Pools

# NOTE: Pools are defined in vm_pools.tf

locals {

  terraform_swarm_pool     = proxmox_virtual_environment_pool.terraform_swarm.pool_id

}
```

File: main.tf

```HCL
# INFO: Build Docker Swarm Managers

module "srv_swarm_manager" {
  source = "../../modules/vm"

  for_each = local.srv_swarm_manager

  name        = each.key
  vm_id       = each.value.vm_id
  cpu         = each.value.cpu
  memory      = each.value.memory
  disk_size   = each.value.disk_size
  mac_address = each.value.mac_address

  node_name   = "pve1"
  template_id = 901

  pool_id = local.terraform_swarm_pool

}
```

## Module supports creating affinity rules for HA placement if required:

File: vm_ha.hcl

```HCL
# INFO: HA rules

# INFO: Wait for servers to register with HA.

resource "time_sleep" "wait_for_ha_registration" {

  depends_on = [module.srv_swarm_manager]

  create_duration = "30s"
}

# INFO: Separate 2 Docker Swarm Managers

# Note: Separating more than two nodes can cause issues. Proxmox enforces strict quorum rules and may prevent a cluster node from rebooting if doing so would violate cluster integrity or separation policies.

resource "proxmox_harule" "keep_swrm_mgr_apart" {
  rule    = "keep_swrm_mgr_apart"
  type    = "resource-affinity"
  comment = "Managed by Terraform: Spread 2 Docker Swarm Managers across nodes"
  resources = [
    "vm:${local.srv_swarm_manager.srv-swrm-mgr1.vm_id}",
    "vm:${local.srv_swarm_manager.srv-swrm-mgr2.vm_id}"
  ]
  affinity = "negative"

  depends_on = [time_sleep.wait_for_ha_registration] # NOTE: Servers must be present and allocated to HA, otherwise errors appear.

}
```

## Module supports enabbling backups for pool-members

### Create pool

File: vm_pool.tf

```HCL
# INFO: Create Resource Pools

resource "proxmox_virtual_environment_pool" "terraform_swarm" {
  comment = "Managed by Terraform"
  pool_id = "Terraform-Swarm"
}
```

### Create backup policy

File: vm_backup.tf

```HCL
# INFO: Manages a Proxmox VE cluster backup job.

# INFO: Backup Docker Swarm Nodes

resource "proxmox_backup_job" "daily_backup_swarm" {
  id             = "daily-backup-swarm"
  schedule       = "*-*-* 01:30"
  comment        = "Managed by Terraform"
  storage        = "nfs-pve"
  pool           = proxmox_virtual_environment_pool.terraform_swarm.id
  mode           = "snapshot"
  compress       = "zstd"
  notes_template = "{{guestname}}, {{vmid}}"

  prune_backups = {
    "keep-last"    = "3"
    "keep-weekly"  = "2"
    "keep-monthly" = "1"
  }
}
```