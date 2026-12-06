# iac-terraform-proxmox
Automating Proxmox 3-node cluster with Terraform.

## Modules:

https://github.com/rtdevx-homelab/iac-terraform-proxmox/tree/main/modules/vm#using-the-module

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.12 |
| <a name="requirement_proxmox"></a> [proxmox](#requirement\_proxmox) | ~> 0.80 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_proxmox"></a> [proxmox](#provider\_proxmox) | 0.124.0 |
| <a name="provider_time"></a> [time](#provider\_time) | 0.14.2 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_srv_ansible"></a> [srv\_ansible](#module\_srv\_ansible) | ./modules/vm | n/a |
| <a name="module_srv_ghactions"></a> [srv\_ghactions](#module\_srv\_ghactions) | ./modules/vm | n/a |
| <a name="module_srv_swarm_manager"></a> [srv\_swarm\_manager](#module\_srv\_swarm\_manager) | ./modules/vm | n/a |
| <a name="module_srv_swarm_nodes"></a> [srv\_swarm\_nodes](#module\_srv\_swarm\_nodes) | ./modules/vm | n/a |
| <a name="module_srv_test"></a> [srv\_test](#module\_srv\_test) | ./modules/vm | n/a |

## Resources

| Name | Type |
|------|------|
| [proxmox_backup_job.daily_backup_ansible](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/backup_job) | resource |
| [proxmox_backup_job.daily_backup_ghactions](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/backup_job) | resource |
| [proxmox_backup_job.daily_backup_swarm](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/backup_job) | resource |
| [proxmox_harule.keep_swrm_mgr_apart](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/harule) | resource |
| [proxmox_virtual_environment_pool.terraform_ansible](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/virtual_environment_pool) | resource |
| [proxmox_virtual_environment_pool.terraform_ghactions](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/virtual_environment_pool) | resource |
| [proxmox_virtual_environment_pool.terraform_swarm](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/virtual_environment_pool) | resource |
| [proxmox_virtual_environment_pool.terraform_test](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/virtual_environment_pool) | resource |
| [time_sleep.wait_for_ha_registration](https://registry.terraform.io/providers/hashicorp/time/latest/docs/resources/sleep) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_proxmox_api_token"></a> [proxmox\_api\_token](#input\_proxmox\_api\_token) | n/a | `string` | n/a | yes |
| <a name="input_proxmox_api_url"></a> [proxmox\_api\_url](#input\_proxmox\_api\_url) | n/a | `string` | n/a | yes |

## Outputs

No outputs.
<!-- END_TF_DOCS -->