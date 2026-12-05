# INFO: # Required Variables (no default values)

variable "mac_address" {
  type = string
}

variable "name" {
  type = string
}

variable "node_name" {
  type = string
}

variable "vm_id" {
  type = number
}

variable "pool_id" {
  type = string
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

variable "memory" {
  type    = number
  default = 4096
}

variable "template_id" {
  type    = number
  default = 901
}