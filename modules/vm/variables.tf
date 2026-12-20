# INFO: # Required Variables (no default values)

variable "ipv4_address" {
  description = "VM IPv4 address in CIDR notation"
  type        = string
}

variable "mac_address" {
  type = string
}

variable "name" {
  type = string
}

variable "node_name" {
  type = string
}

variable "pool_id" {
  type = string
}

variable "vm_id" {
  type = number
}

# INFO: Optional Variables (has a default value)

variable "cpu" {
  type    = number
  default = 1
}

variable "disk_size" {
  type    = number
  default = 15
}

variable "ha_enabled" {
  type    = bool
  default = true
}

variable "ipv4_gateway" {
  description = "VM default gateway"
  type        = string
  default     = "192.168.20.1"
}

variable "memory" {
  type    = number
  default = 4096
}

variable "template_id" {
  type    = number
  default = 901
}