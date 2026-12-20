# Using the module

_File:_ ../../providers.tf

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

_File:_ ../../terraform.tf

```HCL
# INFO: Version of terraform

terraform {
  required_version = ">= 1.12"
}
```

_File:_ ../../locals.tf

```HCL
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

# INFO: Define Proxmox Resource Pools

# NOTE: Pools are defined in vm_pools.tf

locals {

  terraform_swarm_pool     = proxmox_virtual_environment_pool.terraform_swarm.pool_id

}
```

_File:_ ../../main.tf

```HCL
# INFO: Build VM's

# NOTE: Build Docker Swarm Managers

module "srv_swarm_manager" {
  source = "./modules/vm"

  for_each = local.srv_swarm_manager

  name         = each.key
  vm_id        = each.value.vm_id
  cpu          = each.value.cpu
  memory       = each.value.memory
  disk_size    = each.value.disk_size
  ipv4_address = each.value.ipv4_address
  ipv4_gateway = each.value.ipv4_gateway
  mac_address  = each.value.mac_address

  node_name   = "pve1"
  template_id = 901

  pool_id = local.terraform_swarm_pool

}
```

## Module supports creating affinity rules for HA placement if required:

_File:_ ../../main.tf

```HCL
# INFO: HA rules

# NOTE: Wait for servers to register with HA.

resource "time_sleep" "wait_for_ha_registration" {

  depends_on = [module.srv_swarm_manager]

  create_duration = "30s"
}

# ! Separating more than two nodes can cause issues. Proxmox enforces strict quorum rules and may prevent a cluster node from rebooting if doing so would violate cluster integrity or separation policies.

# NOTE: Separate 2 Docker Swarm Managers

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

# NOTE: Separate 2 Docker Swarm Nodes

resource "proxmox_harule" "keep_swrm_node_apart" {
  rule    = "keep_swrm_node_apart"
  type    = "resource-affinity"
  comment = "Managed by Terraform: Spread 2 Docker Swarm Nodes across nodes"
  resources = [
    "vm:${local.srv_swarm_nodes.srv-swrm-node1.vm_id}",
    "vm:${local.srv_swarm_nodes.srv-swrm-node2.vm_id}"
  ]
  affinity = "negative"

  depends_on = [time_sleep.wait_for_ha_registration] # NOTE: Servers must be present and allocated to HA, otherwise errors appear.

}
```

## Module supports enabling backups for pool-members

### Create pools

_File:_ ../../main.tf

```HCL
# INFO: Create Resource Pools

resource "proxmox_virtual_environment_pool" "terraform_swarm" {
  comment = "Managed by Terraform"
  pool_id = "Terraform-Swarm"
}
```

### Create backup policy

_File:_ ../../main.tf

```HCL
# INFO: Manages a Proxmox VE cluster backup job.

# NOTE: Backup Docker Swarm Nodes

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
<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.12 |
| <a name="requirement_proxmox"></a> [proxmox](#requirement\_proxmox) | ~> 0.80 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_null"></a> [null](#provider\_null) | n/a |
| <a name="provider_proxmox"></a> [proxmox](#provider\_proxmox) | ~> 0.80 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [null_resource.bootstrap](https://registry.terraform.io/providers/hashicorp/null/latest/docs/resources/resource) | resource |
| [proxmox_haresource.this](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/haresource) | resource |
| [proxmox_virtual_environment_vm.this](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/virtual_environment_vm) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_cpu"></a> [cpu](#input\_cpu) | n/a | `number` | `1` | no |
| <a name="input_disk_size"></a> [disk\_size](#input\_disk\_size) | n/a | `number` | `15` | no |
| <a name="input_ha_enabled"></a> [ha\_enabled](#input\_ha\_enabled) | n/a | `bool` | `true` | no |
| <a name="input_ipv4_address"></a> [ipv4\_address](#input\_ipv4\_address) | VM IPv4 address in CIDR notation | `string` | n/a | yes |
| <a name="input_ipv4_gateway"></a> [ipv4\_gateway](#input\_ipv4\_gateway) | VM default gateway | `string` | `"192.168.20.1"` | no |
| <a name="input_mac_address"></a> [mac\_address](#input\_mac\_address) | n/a | `string` | n/a | yes |
| <a name="input_memory"></a> [memory](#input\_memory) | n/a | `number` | `4096` | no |
| <a name="input_name"></a> [name](#input\_name) | n/a | `string` | n/a | yes |
| <a name="input_node_name"></a> [node\_name](#input\_node\_name) | n/a | `string` | n/a | yes |
| <a name="input_pool_id"></a> [pool\_id](#input\_pool\_id) | n/a | `string` | n/a | yes |
| <a name="input_template_id"></a> [template\_id](#input\_template\_id) | n/a | `number` | `901` | no |
| <a name="input_vm_id"></a> [vm\_id](#input\_vm\_id) | n/a | `number` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_vm_id"></a> [vm\_id](#output\_vm\_id) | n/a |
| <a name="output_vm_name"></a> [vm\_name](#output\_vm\_name) | n/a |
<!-- END_TF_DOCS -->