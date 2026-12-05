# INFO: Add Proxmox VM's to HA

resource "proxmox_haresource" "this" {
  count = var.ha_enabled ? 1 : 0

  resource_id    = "vm:${proxmox_virtual_environment_vm.this.id}"
  state          = "started"
  comment        = "Managed by Terraform"
  failback       = true
  auto_rebalance = true
}