# INFO: Required Providers

terraform {

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.80"
    }

    time = {
      source = "hashicorp/time"
    }

  }
}

# NOTE: Export api_url and api_token on local machine where you are running terraform from

###################################################################
#vi ~/.config/terraform/proxmox.env
#
#export proxmox_api_url="https://pve1.skynetx.uk:8006/api2/json"
#export proxmox_api_token="terraform@pve!terraform=<token-secret>"
#
#chmod 600 ~/.config/terraform/proxmox.env
#
# Add shell to profile
#source ~/.config/terraform/proxmox.env
#
# Verify
#env | grep TF_VAR
###################################################################

provider "proxmox" {
  endpoint  = var.proxmox_api_url
  api_token = var.proxmox_api_token

  insecure = true
}