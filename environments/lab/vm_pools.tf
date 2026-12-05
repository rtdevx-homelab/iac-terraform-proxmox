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