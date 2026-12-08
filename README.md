# IaC Terraform Proxmox

Terraform configuration for the RTDEVX Homelab Proxmox platform.

# Features

- Modular VM deployment
- Proxmox HA integration
- Resource Pools
- Ceph-backed storage
- DHCP networking with static MAC allocation
- NFS-backed Terraform state
- Cloud-Init integration
- Terraform-managed infrastructure

# Terraform Modules

- [./modules/vm](modules/vm#using-the-module)

# Prerequisites

## Ubuntu Cloud-Init Template

> NOTE: Ubuntu Cloud-init is an open-source tool designed to automate the initialization and customization of cloud instances during their first boot. It simplifies the process of configuring cloud environments by applying user-defined settings automatically.

### Create template image

```SHELL
# Download the image
cd /mnt/pve/nfs-pve/template/iso
wget https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img

# Create VM
qm create 901 --name "tpl-ubuntu-2404-lts" --cores 1 --sockets 1 --memory 2048 --net0 virtio,bridge=vmbr0 --agent 1 --ostype l26

# CD into a directory where iso's are located
# nfs share:
cd /mnt/pve/nfs-pve/template/iso

# Import Disk
qm importdisk 901 noble-server-cloudimg-amd64.img ceph-pool-nvme

# Attach Disk to VM
qm set 901 --scsihw virtio-scsi-pci -scsi0 ceph-pool-nvme:vm-901-disk-0,cache=writeback,discard=on

# Set cloudinit (mount another CD drive with CloudInit)
qm set 901 --ide2 ceph-pool-nvme:cloudinit

# Set boot options
qm set 901 --boot c --bootdisk scsi0

# Create VGA serial port to use Proxmox KVM in the future
qm set 901 --serial0 socket --vga serial0
```

### Add runcmd custom commands to the image

### 1. Create a user-data file

>This will run `https://raw.githubusercontent.com/rtdevx-homelab/iac-ansible-pull/main/scripts/bootstrap.sh` script and enable Ansible pull so the host can now be managed.

>Ansible pull repository: https://github.com/rtdevx-homelab/iac-ansible-pull

`nano /mnt/pve/nfs-pve/snippets/user-data.yaml`

```SHELL
#cloud-config

package_update: true

packages:
  - curl

runcmd:
  - >
    bash -c "$(curl -fsSL https://raw.githubusercontent.com/rtdevx-homelab/iac-ansible-pull/main/scripts/bootstrap.sh)"
```
### 2. Make the file available to Proxmox

Put the file in a Proxmox snippets-enabled storage. Ensure that snippets are enabled for that storage.

```SHELL
nano /mnt/pve/nfs-pve/snippets/user-data.yaml
```

### 3. Attach it to the VM

Set the custom user-data file on the VM, using the storage and file path:

```SHELL
qm set 901 --cicustom "user=nfs-pve:snippets/user-data.yaml"
```

## Convert newly created machine to template

```BASH
qm template 901
```

_Sources:_

- https://cloud-images.ubuntu.com/noble/current/
- https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img
- https://forum.proxmox.com/threads/cloudinit-define-custom-commands-with-runcmd.106219/

## Management Server Setup

Until a secrets management solution is implemented, the Proxmox API token is stored locally on the management server.

> NOTE: Technical debt. Replace with Vault or equivalent secret management solution in the future.

Create the configuration directory:

```bash
mkdir -p ~/.config/terraform
```

Create the environment file:

```bash
vi ~/.config/terraform/proxmox.env
```

Add:

```bash
export TF_VAR_proxmox_api_url="https://<proxmox-url>:8006/api2/json"
export TF_VAR_proxmox_api_token="terraform@pve!terraform=<token-secret>"
```

Secure the file:

```bash
chmod 600 ~/.config/terraform/proxmox.env
```

Load the variables:

```bash
source ~/.config/terraform/proxmox.env
```

Verify:

```bash
env | grep TF_VAR
```

Add to your `.profile`.

```SHELL
echo "source ~/.config/terraform/proxmox.env" >> ~/.profile
```

### Packages

#### Base packages for the management server

```SHELL
sudo apt update && sudo apt install -y git unzip jq curl vim awscli tree qemu-guest-agent && sudo reboot
```

#### Terraform Installation

```SHELL
wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
```

```SHELL
sudo apt update && sudo apt install -y terraform
```

#### Ansible Installation

```SHELL
sudo apt update
sudo apt install -y software-properties-common
sudo add-apt-repository --yes --update ppa:ansible/ansible
sudo apt install -y ansible
ansible --version
```

## Proxmox Server Setup

```SHELL
# Create User
pveum user add terraform@pve

# Create Terraform Role
pveum role add TerraformRole -privs "VM.Allocate VM.Audit VM.Clone VM.Config.CDROM VM.Config.CPU VM.Config.Cloudinit VM.Config.Disk VM.Config.HWType VM.Config.Memory VM.Config.Network VM.Config.Options VM.PowerMgmt VM.GuestAgent.Audit Datastore.AllocateSpace Datastore.Audit Sys.Audit Sys.Modify SDN.Use Sys.Console Pool.Allocate Pool.Audit Datastore.Allocate VM.Backup"

# Assign Terraform Role to Terraform User
pveum aclmod / -user terraform@pve -role TerraformRole

# Generate API Token to access Proxmox via Terraform
pveum user token add terraform@pve provider --privsep 0
```

## Terraform State

Terraform state is stored on a dedicated NFS datastore mounted on the management server.

```text
/mnt/terraform-state/iac-terraform-proxmox
```

Benefits:

- Centralised state storage
- NAS backups
- NAS snapshots
- Simple recovery process

>NOTE: QNAP Advanced Folder Permissions must be disabled on the NFS share used for Terraform state storage. Enabling Advanced Folder Permissions can prevent non-root access despite permissive UNIX permissions.

## Service Account

All managed servers receive a standard automation account: `svc-automation`. The account is provisioned through Terraform and used as the platform automation identity.

## VM Standard

The following baseline is applied to all infrastructure-managed Linux servers:

- Ubuntu Server
- DHCP Networking
- Static MAC Address
- Proxmox HA Enabled
- Terraform Managed
- Resource Pool Membership
- Cloud-Init Enabled
- Automation Account Provisioned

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

# Standard Workflow

Format code:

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

# Architecture Decision Records (ADRs)

The following ADRs capture key architectural decisions made during the design and implementation of the platform.

| ADR | Decision | Rationale |
|------|------------|------------|
| ADR-001 | Ubuntu 24.04 LTS base image | Standardise on a supported LTS release for consistency, stability, and predictable lifecycle management. |
| ADR-002 | Separate repositories for Terraform and Ansible | Separates infrastructure provisioning from operating system configuration and reduces coupling between tooling stacks. |
| ADR-003 | DNS runs outside Docker Swarm | Core platform services should remain available even if the container platform is unavailable or being rebuilt. |
| ADR-004 | Proxmox HA owns workload placement | Terraform creates infrastructure; Proxmox HA controls runtime scheduling, migration, and failover decisions. |
| ADR-005 | NFS-backed Terraform state | Provides centralised state storage with NAS snapshots and backups while keeping the platform simple and self-hosted. |
| ADR-006 | `svc-automation` standard automation account | Establishes a single automation identity for Terraform, Cloud-Init, Ansible Pull, and future operational tasks. |
| ADR-007 | DHCP with static MAC reservations | Centralises address management within DNS/DHCP services while maintaining predictable host addressing. |
| ADR-008 | Cloud-Init bootstrap managed through Proxmox template configuration | Bootstrap is delivered through the Ubuntu Cloud-Init template rather than Terraform uploads, reducing complexity and avoiding SSH dependencies. |
| ADR-009 | Ansible Pull configuration model | Hosts self-configure from Git rather than requiring dedicated Ansible control nodes, inventories, or orchestration infrastructure. |
| ADR-010 | Resource Pool-based backups | Backup policies are applied to logical workload groups rather than individual VMs, simplifying operations and future scaling. |
| ADR-011 | Terraform state stored on NFS | Provides centralized local state storage with NAS snapshots and backups while avoiding additional cloud dependencies.
| ADR-012 | Terraform explicit dependencies | Module that is building server sets has dependencies on the previous set. Parallel builds saturate disk I/O. Wait introduced.

# Related Repositories

| Repository | Purpose |
|------------|---------|
| `rtdevx-homelab\iac-terraform-proxmox` | Provisions and manages infrastructure including virtual machines, HA resources, resource pools, networking, storage configuration, and cloud-init integration. |
| `rtdevx-homelab\iac-ansible-pull` | Manages operating system configuration, baseline hardening, package installation, updates, and workload-specific server roles using Ansible Pull. |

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
| [proxmox_harule.keep_swrm_node_apart](https://registry.terraform.io/providers/bpg/proxmox/latest/docs/resources/harule) | resource |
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
