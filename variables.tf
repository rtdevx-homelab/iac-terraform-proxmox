# INFO: # Required Variables (no default values)

variable "proxmox_api_url" {
  type = string
}
variable "proxmox_api_token" {
  type      = string
  sensitive = true
}

# INFO: Optional Variables (has a default value)