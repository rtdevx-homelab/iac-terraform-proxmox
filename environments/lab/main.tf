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

  node_name   = "pve2"
  template_id = 901

  pool_id = local.terraform_swarm_pool

}

# INFO: Build Docker Swarm Nodes

module "srv_swarm_nodes" {
  source = "../../modules/vm"

  for_each = local.srv_swarm_nodes

  name        = each.key
  vm_id       = each.value.vm_id
  cpu         = each.value.cpu
  memory      = each.value.memory
  disk_size   = each.value.disk_size
  mac_address = each.value.mac_address

  node_name   = "pve2"
  template_id = 901

  pool_id = local.terraform_swarm_pool

  depends_on = [module.srv_swarm_manager] # NOTE: Parallel builds saturate disk I/O. Wait.

}

# INFO: Build Ansible servers

module "srv_ansible" {
  source = "../../modules/vm"

  for_each = local.srv_ansible

  name        = each.key
  vm_id       = each.value.vm_id
  cpu         = each.value.cpu
  memory      = each.value.memory
  disk_size   = each.value.disk_size
  mac_address = each.value.mac_address

  node_name   = "pve2"
  template_id = 901

  pool_id = local.terraform_ansible_pool

  depends_on = [module.srv_swarm_nodes] # NOTE: Parallel builds saturate disk I/O. Wait.
}

# INFO: Build GitHub Actions Runners servers

module "srv_ghactions" {
  source = "../../modules/vm"

  for_each = local.srv_ghactions

  name        = each.key
  vm_id       = each.value.vm_id
  cpu         = each.value.cpu
  memory      = each.value.memory
  disk_size   = each.value.disk_size
  mac_address = each.value.mac_address

  node_name   = "pve2"
  template_id = 901

  pool_id = local.terraform_ghactions_pool

  depends_on = [module.srv_ansible] # NOTE: Parallel builds saturate disk I/O. Wait.
}

# INFO: Build Test servers

module "srv_test" {
  source = "../../modules/vm"

  for_each = local.srv_test

  name        = each.key
  vm_id       = each.value.vm_id
  cpu         = each.value.cpu
  memory      = each.value.memory
  disk_size   = each.value.disk_size
  mac_address = each.value.mac_address

  node_name   = "pve2"
  template_id = 901

  pool_id = local.terraform_test_pool

  depends_on = [module.srv_ghactions] # NOTE: Parallel builds saturate disk I/O. Wait.
}