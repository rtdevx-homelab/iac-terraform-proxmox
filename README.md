# iac-terraform-proxmox
Automating Proxmox 3-node cluster with Terraform.

# IaC Terraform Proxmox

Infrastructure as Code (IaC) repository used to provision and manage the RTDEVX Homelab platform on Proxmox VE using Terraform.

The platform is designed around a small set of principles:

- Terraform manages infrastructure lifecycle.
- Ansible manages operating system configuration.
- Proxmox HA manages workload placement.
- Infrastructure should be reproducible, modular, and documented.
- Changes should be small, iterative, and reversible.

---

# Architecture

```text
Terraform
    ↓
Proxmox API
    ↓
Virtual Machines
    ↓
Cloud-Init
    ↓
Bootstrap
    ↓
Ansible Pull
    ↓
Role Configuration
```

Terraform is responsible for infrastructure provisioning only.

Examples:

- Virtual Machines
- HA Resources
- Resource Pools
- Networking
- Storage Configuration
- Cloud-Init Bootstrap

Operating system configuration is handled by the companion repository:

```text
iac-ansible-pull
```

---

# Features

Current functionality includes:

- Modular VM deployment
- Proxmox HA integration
- Resource Pool management
- DHCP networking
- Static MAC assignment
- Cloud-Init integration
- NFS-backed Terraform state
- Ceph-backed VM storage
- Bootstrap service account provisioning

---

# State Management

Terraform state is stored on a dedicated NFS datastore mounted on the management server.

Example:

```text
/mnt/terraform-state/iac-terraform-proxmox
```

Benefits:

- Centralised state storage
- NAS backups
- NAS snapshots
- Simple recovery process

---

# Service Account

All managed servers receive a standard automation account:

```text
svc-automation
```

The account is provisioned through Terraform and used as the platform automation identity.

Responsibilities:

- Terraform bootstrap access
- Ansible Pull execution
- Automation and maintenance tasks

---

# VM Standard

All standard Linux servers are built according to the following baseline:

- Ubuntu Server
- DHCP Networking
- Static MAC Address
- Proxmox HA Enabled
- Terraform Managed
- Resource Pool Membership
- Cloud-Init Enabled
- Automation Account Provisioned

---

# Resource Pools

Infrastructure is organised into Proxmox Resource Pools.

Examples:

```text
Terraform-Swarm
Terraform-Ansible
Terraform-GitHub
Terraform-Test
```

Benefits:

- Simplified administration
- Logical workload separation
- Backup targeting
- Future permission delegation

---

# High Availability

All production infrastructure is added to Proxmox HA.

Terraform automatically registers workloads as HA resources.

Example:

```text
Terraform
    ↓
Create VM
    ↓
Add VM to HA
```

Selective affinity rules are used where appropriate.

Example:

```text
Docker Swarm Managers
```

are separated across cluster nodes to improve resilience.

> NOTE: Separating more than two nodes can cause issues. Proxmox enforces strict quorum rules and may prevent a cluster node from rebooting if doing so would violate cluster integrity or separation policies.

---

# Naming Convention

Examples:

```text
srv-swrm-mgr1
srv-swrm-mgr2
srv-swrm-mgr3

srv-swrm-node1
srv-swrm-node2
srv-swrm-node3

srv-ghactions1

srv-test1
```

Naming follows:

```text
<type>-<service>-<instance>
```

Where possible, names should describe purpose rather than implementation details.

---

# Workflow

Format Terraform:

```bash
terraform fmt -recursive
```

Validate configuration:

```bash
terraform validate
```

Review changes:

```bash
terraform plan
```

Apply infrastructure:

```bash
terraform apply
```

Destroy infrastructure:

```bash
terraform destroy
```

---

# Design Decisions

The platform intentionally separates responsibilities:

| Component | Responsibility |
|------------|---------------|
| Terraform | Infrastructure lifecycle |
| Proxmox HA | Runtime workload placement |
| Cloud-Init | Initial bootstrap |
| Ansible Pull | Operating system configuration |
| Docker Roles | Container platform configuration |

This keeps each layer focused on a single responsibility and reduces operational complexity.

---

# Future Enhancements

Planned improvements include:

- Automated bootstrap execution through Cloud-Init
- Docker role integration
- Docker Swarm deployment
- GitHub Actions runner deployment
- Monitoring and observability
- Secret management
- Multi-node affinity policies
- Desktop management through Ansible Pull

---

# License

This project is licensed under the MIT License.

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