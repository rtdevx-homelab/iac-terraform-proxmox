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

> **NOTE:** Cloud-Init configures initial guest identity, networking and SSH access at first boot. Software bootstrap and ongoing configuration are handled separately.

#### Create template image

Run these commands on a Proxmox node with access to `nfs-pve` and `ceph-pool-nvme`:

```bash
# Download the Ubuntu 24.04 LTS cloud image
cd /mnt/pve/nfs-pve/template/iso
wget https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img

# Create the base VM
qm create 901 --name tpl-ubuntu-2404-lts --cores 1 --sockets 1 --memory 2048 --net0 virtio,bridge=vmbr0 --agent 1 --ostype l26

# Import and attach the system disk
qm importdisk 901 noble-server-cloudimg-amd64.img ceph-pool-nvme
qm set 901 --scsihw virtio-scsi-pci --scsi0 ceph-pool-nvme:vm-901-disk-0,cache=writeback,discard=on

# Attach the Cloud-Init drive
qm set 901 --ide2 ceph-pool-nvme:cloudinit

# Configure boot and serial console
qm set 901 --boot order=scsi0
qm set 901 --serial0 socket --vga serial0

# Convert to a template
qm template 901
```

> **NOTE:** VM ID `901` and volume name `vm-901-disk-0` assume a new template and first imported disk. Confirm the disk volume reported by `qm importdisk` before attaching it. Do not overwrite an existing VM or template.

> **NOTE:** `--agent 1` enables the Proxmox-side QEMU Guest Agent interface; it does not install the package inside Ubuntu. Bootstrap installs and enables `qemu-guest-agent` later. Static IP configuration means bootstrap does not depend on agent-based IP discovery.

**Sources:**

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

The token ID above matches the `provider` token created in **Proxmox Server Setup**. If the actual token has another name, use the exact identifier already configured in Proxmox.

Secure and load the file:

```bash
chmod 600 ~/.config/terraform/proxmox.env
source ~/.config/terraform/proxmox.env
```

Verify variable presence **without displaying the secret**:

```bash
test -n "${TF_VAR_proxmox_api_url:-}" && echo "Proxmox API URL configured"
test -n "${TF_VAR_proxmox_api_token:-}" && echo "Proxmox API token configured"
```

Load it for future shell sessions by adding the following line to `~/.profile` (once):

```bash
source ~/.config/terraform/proxmox.env
```

#### SSH Configuration (ADR-007, ADR-008)

Terraform connects from `srv-mgmt1` to newly provisioned VMs using the standard `svc-automation` identity:

- **ADR-007:** Terraform provides a known static IPv4 address, avoiding a dependency on QEMU Guest Agent for IP discovery.
- **ADR-008:** Terraform `remote-exec` connects over SSH and executes the initial bootstrap script.

The private key on `srv-mgmt1` must match the public key injected into VM instances through Cloud-Init. **Reuse the existing `id_homelab` key; do not generate a replacement if its public key is already deployed.**

Create the SSH directory and install the existing private key at `~/.ssh/id_homelab` using a secure transfer method:

```bash
mkdir -p ~/.ssh
chmod 700 ~/.ssh
chmod 600 ~/.ssh/id_homelab
```

> **Security:** Never commit the private key to Git, paste it into Terraform files, or distribute it through the bootstrap script.

Edit `~/.ssh/config`:

```sshconfig
Host srv-*
    User svc-automation
    IdentityFile ~/.ssh/id_homelab
    IdentitiesOnly yes
```

```bash
chmod 600 ~/.ssh/config
```

The `Host srv-*` rule applies when using matching DNS names; Terraform connects directly to the static IPv4 address and therefore specifies the credentials explicitly:

```hcl
connection {
  type        = "ssh"
  user        = "svc-automation"
  private_key = file(pathexpand("~/.ssh/id_homelab"))
  host        = split("/", var.ipv4_address)[0]
  timeout     = "5m"
}
```

Verify connectivity to an already provisioned test VM:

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

Reboot if required by package or system updates. The management server's QEMU Guest Agent is separate from the agent installed later in managed VMs.

##### Terraform Installation

```bash
wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update
sudo apt install -y terraform
```

##### Optional: Ansible Installation

Ansible is **not required on `srv-mgmt1`** for the Ansible Pull architecture, but may be installed for local development, testing, or troubleshooting:

```bash
sudo apt update
sudo apt install -y software-properties-common
sudo add-apt-repository --yes --update ppa:ansible/ansible
sudo apt install -y ansible
ansible --version
```

### Proxmox Server Setup

Run on a Proxmox node with suitable administrative permissions:

```bash
# Create the Terraform API user
pveum user add terraform@pve

# Define the Terraform role
pveum role add TerraformRole -privs "VM.Allocate VM.Audit VM.Clone VM.Config.CDROM VM.Config.CPU VM.Config.Cloudinit VM.Config.Disk VM.Config.HWType VM.Config.Memory VM.Config.Network VM.Config.Options VM.PowerMgmt VM.GuestAgent.Audit Datastore.AllocateSpace Datastore.Audit Sys.Audit Sys.Modify SDN.Use Sys.Console Pool.Allocate Pool.Audit Datastore.Allocate VM.Backup"

# Assign the role
pveum aclmod / -user terraform@pve -role TerraformRole

# Generate API token: capture its secret when initially created
pveum user token add terraform@pve provider --privsep 0
```

> **NOTE:** With `--privsep 0`, the token inherits the user permissions. Review the role and ACL scope against least-privilege requirements. These are initial setup commands, not intended to run repeatedly against an already-configured user or role.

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

> **NOTE:** Shared state storage does not itself establish Terraform state locking. Avoid concurrent `terraform apply` runs and document the chosen locking strategy if multiple operators or automation runners are introduced.

## Service Account

All managed servers receive the standard `svc-automation` account. Cloud-Init creates the account and injects its SSH public key. Terraform uses the corresponding private key from `srv-mgmt1` for one-time bootstrap; Ansible Pull subsequently handles ongoing configuration.

The bootstrap account must have the required privilege to run the bootstrap script (for example, appropriately scoped passwordless `sudo`).

## VM Standard

The following baseline is applied to infrastructure-managed Linux servers:

- Ubuntu Server 24.04 LTS
- Terraform-managed static IPv4 address and gateway
- Cloud-Init network and host identity configuration
- Proxmox HA for production workloads
- Terraform management
- Resource Pool membership
- `svc-automation` account and SSH key injection
- Bootstrap with Terraform `remote-exec`
- Ongoing configuration through Ansible Pull

> **NOTE:** Terraform-assigned IPv4 addresses must be unique and excluded from conflicting DHCP allocations. DNS records should match the assigned addresses.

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

Where possible, names describe purpose rather than implementation details.

## High Availability

All production infrastructure is added to Proxmox HA. Terraform registers workloads as HA resources, while Proxmox HA controls runtime placement and failover.

```text
Terraform
    |
    +-- Create VM
    |
    +-- Register VM as HA resource
```

Selective affinity/anti-affinity rules are used where appropriate, for example to separate Docker Swarm manager VMs across cluster nodes.

> **NOTE:** Strict Proxmox HA affinity rules may prevent workload recovery when placement constraints cannot be satisfied. Evaluate such rules against available cluster capacity and failure scenarios. HA placement policies are distinct from cluster quorum requirements.

## Standard Workflow

Format code:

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

Destroy infrastructure (destructive; review the plan first):

```bash
terraform plan -destroy
terraform destroy
```

### VM Bootstrap

After provisioning and Cloud-Init's initial identity and networking setup, Terraform uses `remote-exec` to connect to the VM's known static IP address with `svc-automation` and execute the bootstrap script.

The bootstrap is responsible for:

- Installing required system packages and QEMU Guest Agent
- Installing Ansible Pull prerequisites
- Installing and enabling the Ansible Pull systemd service and timer

Subsequent operating system configuration is handled by Ansible Pull. The bootstrap script should be idempotent so retries are safe. A successful VM creation alone does not prove bootstrap or Ansible Pull completed; verify the systemd units and logs on a newly created test instance.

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
| `rtdevx-homelab/iac-terraform-proxmox` | Provisions and manages VMs, HA resources, resource pools, networking, storage configuration, and Cloud-Init integration. |
| `rtdevx-homelab/iac-ansible-pull` | Manages operating system configuration, baseline hardening, package installation, updates, and workload-specific server roles using Ansible Pull. |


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
