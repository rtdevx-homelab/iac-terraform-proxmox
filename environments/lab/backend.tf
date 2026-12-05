# INFO: Terraform Backend

terraform {
  backend "local" {
    path = "/mnt/terraform-state/iac-terraform-proxmox/terraform.tfstate"
  }
}