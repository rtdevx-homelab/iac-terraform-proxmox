# INFO: HA rules

# INFO: Wait for servers to register with HA.

resource "time_sleep" "wait_for_ha_registration" {

  depends_on = [module.srv_swarm_manager]

  create_duration = "30s"
}

# INFO: Separate 2 Docker Swarm Managers

# Note: Separating more than two nodes can cause issues. Proxmox enforces strict quorum rules and may prevent a cluster node from rebooting if doing so would violate cluster integrity or separation policies.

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

# INFO: Separate 2 Docker Swarm Nodes

# Note: Separating more than two nodes can cause issues. Proxmox enforces strict quorum rules and may prevent a cluster node from rebooting if doing so would violate cluster integrity or separation policies.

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