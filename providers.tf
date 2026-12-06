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

provider "proxmox" {
  endpoint  = var.proxmox_api_url
  api_token = var.proxmox_api_token

  insecure = true
}