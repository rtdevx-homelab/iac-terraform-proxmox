# IaC Terraform Proxmox

Terraform configuration for the RTDEVX Homelab Proxmox platform.

## Features

- Modular VM deployment
- Proxmox HA integration
- Resource Pools
- Ceph-backed storage
- Terraform-managed static IPv4 networking
- NFS-backed Terraform state
- Cloud-Init integration
- SSH-based bootstrap followed by Ansible Pull
- Terraform-managed infrastructure

## Terraform Modules

- `./modules/vm`

## Prerequisites

### Ubuntu Cloud-Init Template

> **NOTE:** Cloud-Init automates initial guest configuration on first boot. In this platform it provides hostname, networking, the automation account and SSH access. Terraform executes the software bootstrap separately.

#### Create template image

The Ubuntu Cloud-Init template is created using `scripts/create-template.sh`.

Run the script on a Proxmox node with access to `nfs-pve` and `ceph-pool-nvme`.

```bash
sudo ./scripts/create-template.sh
```

The script downloads the Ubuntu cloud image, creates the VM, imports the disk into Ceph, configures Cloud-Init and converts the VM into a reusable template.

> **NOTE:** The script validates the target environment and refuses to overwrite existing VMs or templates. If creation fails, the partially configured VM is retained for troubleshooting.

##### Manual template creation (fallback)

The following commands document the equivalent manual process for troubleshooting or recovery.

```bash
# Download the Ubuntu 24.04 LTS cloud image
cd /mnt/pve/nfs-pve/template/iso
wget https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img

# Create the base VM
qm create 901 \
    --name tpl-ubuntu-2404-lts \
    --cores 1 \
    --sockets 1 \
    --memory 2048 \
    --net0 virtio,bridge=vmbr0 \
    --agent 1 \
    --ostype l26

# Import the system disk into Ceph
qm importdisk 901 noble-server-cloudimg-amd64.img ceph-pool-nvme

# Attach the imported disk
qm set 901 \
    --scsihw virtio-scsi-pci \
    --scsi0 ceph-pool-nvme:vm-901-disk-0,cache=writeback,discard=on

# Attach the Cloud-Init drive
qm set 901 --ide2 ceph-pool-nvme:cloudinit

# Configure boot options
qm set 901 --boot order=scsi0

# Configure serial console
qm set 901 --serial0 socket --vga serial0

# Convert VM into template
qm template 901
```

> **NOTE:** VM ID `901` and volume name `vm-901-disk-0` assume a new template and first imported disk. Confirm the actual volume reported by `qm importdisk` or `qm config 901` before attaching it. Do not overwrite an existing VM or template.

> **NOTE:** `--agent 1` enables the Proxmox-side QEMU Guest Agent interface but does not install the package inside Ubuntu. Bootstrap installs and enables `qemu-guest-agent` later. Static IPv4 configuration means bootstrap does not depend on guest-agent IP discovery.

> **NOTE:** The script discovers the imported disk automatically; the manual procedure assumes a disk identifier. Confirm that both methods result in equivalent VM configurations.

##### Validation

Inspect the resulting template:

```bash
qm config 901
```

Confirm:

- The VM is marked as a template.
- The system disk is attached as `scsi0`.
- The Cloud-Init drive is attached as `ide2`.
- Boot order references `scsi0`.
- The QEMU Guest Agent interface is enabled.
- A serial console is configured.

> **NOTE:** Template creation alone does not validate guest initialisation. Test a clone and verify Cloud-Init networking, SSH access and bootstrap execution.

##### Sources

- [Ubuntu Noble cloud images](https://cloud-images.ubuntu.com/noble/current/)
- [Ubuntu Noble AMD64 image](https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img)

### Management Server Setup

Until a secrets management solution is implemented, the Proxmox API token is stored locally on the management server (`srv-mgmt1`).

> **Technical debt:** Replace local plaintext token storage with Vault or an equivalent secrets management solution.

Create the configuration directory and environment file:

```bash
mkdir -p ~/.config/terraform
chmod 700 ~/.config/terraform
vi ~/.config/terraform/proxmox.env
```

Add the Proxmox API settings:

```bash
export TF_VAR_proxmox_api_url="https://<proxmox-url>:8006/api2/json"
export TF_VAR_proxmox_api_token="terraform@pve!provider=<token-secret>"
```

The token ID shown matches the `provider` token created in **Proxmox Server Setup**. If an existing token uses another identifier, use its actual name consistently.

Secure and load the environment file:

```bash
chmod 600 ~/.config/terraform/proxmox.env
source ~/.config/terraform/proxmox.env
```

Verify that the variables are populated **without printing the token**:

```bash
test -n "${TF_VAR_proxmox_api_url:-}" && echo "Proxmox URL configured"
test -n "${TF_VAR_proxmox_api_token:-}" && echo "Proxmox API token configured"
```

Add the following line to `~/.profile` once to load the environment automatically:

```bash
source ~/.config/terraform/proxmox.env
```

#### SSH Configuration (ADR-007 and ADR-008)

Terraform uses SSH from `srv-mgmt1` to run the initial bootstrap against each VM:

- **ADR-007:** Terraform provides a known static IPv4 address without needing QEMU Guest Agent IP discovery.
- **ADR-008:** Terraform `remote-exec` accesses the VM as `svc-automation` to execute bootstrap.

The management server must hold the private key corresponding to the public key injected through Cloud-Init. Reuse the existing `id_homelab` key pair; do not generate a replacement when the public key has already been deployed.

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh

# Secure the existing private key once installed at this path
chmod 600 ~/.ssh/id_homelab
```

> **Security:** Transfer the private key securely. Never commit it to Git or include it in Terraform configuration, logs or bootstrap scripts.

Add to `~/.ssh/config`:

```sshconfig
Host srv-*
    User svc-automation
    IdentityFile ~/.ssh/id_homelab
    IdentitiesOnly yes
```

```bash
chmod 600 ~/.ssh/config
```

This SSH host pattern applies to matching hostnames. Terraform connects by static IP and sets the SSH connection explicitly:

```hcl
connection {
  type        = "ssh"
  user        = "svc-automation"
  private_key = file(pathexpand("~/.ssh/id_homelab"))
  host        = split("/", var.ipv4_address)[0]
  timeout     = "5m"
}
```

Verify access to a provisioned test VM:

```bash
ssh svc-automation@<vm-ip-address>
whoami
```

Expected user: `svc-automation`.

#### Packages

##### Base packages for the management server

```bash
sudo apt update
sudo apt install -y git unzip jq curl vim awscli tree qemu-guest-agent
```

Reboot if required by system updates. QEMU Guest Agent installed on the management VM is separate from the package installed later on other VMs via bootstrap.

##### Terraform Installation

```bash
wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update
sudo apt install -y terraform
```

##### Optional: Ansible Installation

Ansible does not need to run on `srv-mgmt1` for the Ansible Pull architecture. It may be installed for development, testing and troubleshooting:

```bash
sudo apt update
sudo apt install -y software-properties-common
sudo add-apt-repository --yes --update ppa:ansible/ansible
sudo apt install -y ansible
ansible --version
```

### Proxmox Server Setup

Run this initial setup from a Proxmox node using an administrator account:

```bash
# Create Terraform API user
pveum user add terraform@pve

# Define the Terraform role
pveum role add TerraformRole -privs "VM.Allocate VM.Audit VM.Clone VM.Config.CDROM VM.Config.CPU VM.Config.Cloudinit VM.Config.Disk VM.Config.HWType VM.Config.Memory VM.Config.Network VM.Config.Options VM.PowerMgmt VM.GuestAgent.Audit Datastore.AllocateSpace Datastore.Audit Sys.Audit Sys.Modify SDN.Use Sys.Console Pool.Allocate Pool.Audit Datastore.Allocate VM.Backup"

# Assign role to Terraform user
pveum aclmod / -user terraform@pve -role TerraformRole

# Create provider token and securely record the displayed secret
pveum user token add terraform@pve provider --privsep 0
```

> **NOTE:** With `--privsep 0`, the API token inherits the user permissions. Review the role and ACL scope against least-privilege requirements. Do not rerun user, role or token creation against an already configured installation without checking existing objects.

## Terraform State

Terraform state is stored on a dedicated NFS datastore mounted on the management server:

```text
/mnt/terraform-state/iac-terraform-proxmox
```

Benefits:

- Centralised state storage
- NAS backups and snapshots
- Simple recovery process

> **NOTE:** QNAP Advanced Folder Permissions must be disabled on the NFS share used for Terraform state storage. Enabling them can prevent non-root access despite permissive UNIX permissions.

> **NOTE:** A shared NFS location does not automatically provide safe coordination of concurrent Terraform operations. Avoid simultaneous `terraform apply` runs and establish an appropriate state-locking strategy before introducing multiple operators or automation runners.

## Service Account

Managed servers use the standard `svc-automation` account. In the Terraform workflow, Cloud-Init provisions the account and injects its SSH public key. Terraform connects using the corresponding private key from `srv-mgmt1`.

The reusable bootstrap script also creates the account if it is executed manually on a host where the account does not exist. Bootstrap does **not** install SSH public keys.

Bootstrap configures the sudo privileges required for Ansible Pull. Privilege scope should be reviewed as the platform matures.

## VM Standard

The following baseline is applied to infrastructure-managed Linux servers:

- Ubuntu Server 24.04 LTS
- Terraform-managed static IPv4 address and gateway
- Cloud-Init hostname, networking and initial SSH configuration
- Proxmox HA for production workloads
- Terraform management
- Resource Pool membership
- `svc-automation` account
- Terraform `remote-exec` for initial bootstrap
- Ansible Pull for ongoing configuration

> **NOTE:** Addresses assigned by Terraform must be unique and excluded from conflicting DHCP allocations. DNS records should correspond to the configured addresses.

## Naming Convention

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

## High Availability

Production infrastructure is registered with Proxmox HA. Terraform provisions and registers workloads; Proxmox HA controls runtime scheduling, migration and failover.

Selective affinity or anti-affinity rules are applied where appropriate, for example to separate Docker Swarm managers across cluster nodes.

> **NOTE:** Strict HA placement constraints can prevent workloads from recovering if their requirements cannot be met. Evaluate affinity rules against available nodes and failure scenarios. Placement constraints are distinct from cluster quorum requirements.

## Standard Workflow

Format configuration:

```bash
terraform fmt -recursive
```

Initialise and validate:

```bash
terraform init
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

Review destructive actions before destroying infrastructure:

```bash
terraform plan -destroy
terraform destroy
```

### VM Bootstrap

After Cloud-Init has established network identity and initial access, Terraform connects over SSH and executes the published `bootstrap.sh` script.

Bootstrap:

- Waits for Cloud-Init to complete when available and enabled, reporting recoverable warnings.
- Installs Ansible Pull dependencies and QEMU Guest Agent.
- Handles package-manager lock contention with a bounded wait.
- Ensures the `svc-automation` account exists and prepares Ansible directory permissions.
- Installs the Ansible Pull systemd service and timer.
- Runs the initial `main.yml` configuration before enabling ongoing timer execution.

Further OS configuration is managed through Ansible Pull. Bootstrap should remain rerunnable without duplicating local accounts, and its service and timer status should be verified on a fresh clone.

See `iac-ansible-pull/scripts/README.md` for bootstrap rationale and troubleshooting notes.

## Architecture Decision Records (ADRs)

The following ADRs capture key architectural decisions made during the design and implementation of the platform.

| ADR | Decision | Rationale |
|---|---|---|
| ADR-001 | Ubuntu 24.04 LTS base image | Standardise on a supported LTS release for consistency, stability, and predictable lifecycle management. |
| ADR-002 | Separate repositories for Terraform and Ansible | Separates infrastructure provisioning from operating system configuration and reduces coupling between tooling stacks. |
| ADR-003 | DNS runs outside Docker Swarm | Core platform services remain available independently of the container platform. |
| ADR-004 | Proxmox HA owns workload placement | Terraform provisions infrastructure; Proxmox HA manages runtime scheduling, migration, and failover. |
| ADR-005 | NFS-backed Terraform state | Provides centralised state storage with NAS snapshots and backups while remaining self-hosted. |
| ADR-006 | `svc-automation` standard automation account | Establishes a consistent automation identity for Cloud-Init, SSH, Ansible Pull, and operational tasks. |
| ADR-007 | Terraform-managed static IPv4 addressing | Cloud-Init configures IP addresses and gateways defined in Terraform, eliminating DHCP reservation and QEMU Guest Agent dependencies for bootstrap connectivity. |
| ADR-008 | Terraform `remote-exec` bootstrap | Executes the bootstrap script over SSH after VM creation, avoiding custom Cloud-Init snippets and additional image-building dependencies. |
| ADR-009 | Ansible Pull configuration model | Hosts self-configure from Git without requiring dedicated Ansible control nodes or orchestration infrastructure. |
| ADR-010 | Resource Pool-based backups | Backup policies target logical workload groups rather than individual VMs, simplifying operations and scaling. |
| ADR-011 | Cloud-Init limited to initial VM configuration | Cloud-Init manages hostname, networking, automation account, and SSH keys; bootstrap and ongoing configuration are delegated to Terraform and Ansible Pull. |
| ADR-012 | Terraform explicit dependencies | Sequential provisioning of VM groups prevents excessive parallel operations from saturating storage I/O. |
| ADR-013 | Minimal Ubuntu Cloud-Init template | Retain the standard Ubuntu cloud image and defer Packer or `virt-customize` until dedicated image customisation becomes necessary. |

## Related Repositories

| Repository | Purpose |
|---|---|
| `rtdevx-homelab/iac-terraform-proxmox` | Creates and manages infrastructure including VMs, HA resources, resource pools, networking, storage configuration and Cloud-Init integration. |
| `rtdevx-homelab/iac-ansible-pull` | Manages baseline OS configuration, hardening, packages, updates and workload-specific server roles through Ansible Pull. |
<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.12 |
| <a name="requirement_proxmox"></a> [proxmox](#requirement\_proxmox) | ~> 0.80 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_proxmox"></a> [proxmox](#provider\_proxmox) | 0.127.0 |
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