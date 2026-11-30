
resource "proxmox_haresource" "test01" {

  resource_id    = "vm:${proxmox_virtual_environment_vm.test01.id}"
  state          = "started"
  comment        = "Managed by Terraform"
  failback       = true
  auto_rebalance = true
}

resource "proxmox_haresource" "test02" {

  resource_id    = "vm:${proxmox_virtual_environment_vm.test02.id}"
  state          = "started"
  comment        = "Managed by Terraform"
  failback       = true
  auto_rebalance = true
}

resource "proxmox_harule" "keep_test_apart" {
  rule      = "test-apart"
  type      = "resource-affinity"
  comment   = "Spread Test Servers across nodes"
  resources = ["vm:${proxmox_virtual_environment_vm.test01.id}", "vm:${proxmox_virtual_environment_vm.test02.id}"]
  affinity  = "negative"
}