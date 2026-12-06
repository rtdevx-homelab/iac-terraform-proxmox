# INFO: Contains any data sources

// This will fetch the set of all HA resource identifiers.
#data "proxmox_haresources" "example_all" {}

# INFO: This will fetch the set of HA resource identifiers that correspond to virtual machines.
#data "proxmox_haresources" "terraform_vms" {
#  type = "vm"
#}