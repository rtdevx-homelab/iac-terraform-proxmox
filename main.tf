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

# NOTE: Build Docker Swarm Nodes

module "srv_swarm_nodes" {
  source = "./modules/vm"

  for_each = local.srv_swarm_nodes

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

  depends_on = [module.srv_swarm_manager] # NOTE: Parallel builds saturate disk I/O. Wait.

}

# NOTE: Build Ansible servers

module "srv_ansible" {
  source = "./modules/vm"

  for_each = local.srv_ansible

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

  pool_id = local.terraform_ansible_pool

  depends_on = [module.srv_swarm_nodes] # NOTE: Parallel builds saturate disk I/O. Wait.
}

# NOTE: Build GitHub Actions Runners servers

module "srv_ghactions" {
  source = "./modules/vm"

  for_each = local.srv_ghactions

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

  pool_id = local.terraform_ghactions_pool

  depends_on = [module.srv_ansible] # NOTE: Parallel builds saturate disk I/O. Wait.
}

# NOTE: Build Test servers

module "srv_test" {
  source = "./modules/vm"

  for_each = local.srv_test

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

  pool_id = local.terraform_test_pool

  depends_on = [module.srv_ghactions] # NOTE: Parallel builds saturate disk I/O. Wait.
}

# INFO: Create Resource Pools

resource "proxmox_virtual_environment_pool" "terraform_swarm" {
  comment = "Managed by Terraform"
  pool_id = "Terraform-Swarm"
}

resource "proxmox_virtual_environment_pool" "terraform_ansible" {
  comment = "Managed by Terraform"
  pool_id = "Terraform-Ansible"
}

resource "proxmox_virtual_environment_pool" "terraform_ghactions" {
  comment = "Managed by Terraform"
  pool_id = "Terraform-GitHubActions"
}

resource "proxmox_virtual_environment_pool" "terraform_test" {
  comment = "Managed by Terraform"
  pool_id = "Terraform-Test"
}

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

# NOTE: Backup Ansible Nodes

resource "proxmox_backup_job" "daily_backup_ansible" {
  id             = "daily-backup-ansible"
  schedule       = "*-*-* 02:30"
  comment        = "Managed by Terraform"
  storage        = "nfs-pve"
  pool           = proxmox_virtual_environment_pool.terraform_ansible.id
  mode           = "snapshot"
  compress       = "zstd"
  notes_template = "{{guestname}}, {{vmid}}"

  prune_backups = {
    "keep-last"    = "3"
    "keep-weekly"  = "2"
    "keep-monthly" = "1"
  }
}

# NOTE: Backup GitHub Actions Nodes

resource "proxmox_backup_job" "daily_backup_ghactions" {
  id             = "daily-backup-ghactions"
  schedule       = "*-*-* 03:30"
  comment        = "Managed by Terraform"
  storage        = "nfs-pve"
  pool           = proxmox_virtual_environment_pool.terraform_ghactions.id
  mode           = "snapshot"
  compress       = "zstd"
  notes_template = "{{guestname}}, {{vmid}}"

  prune_backups = {
    "keep-last"    = "3"
    "keep-weekly"  = "2"
    "keep-monthly" = "1"
  }
}