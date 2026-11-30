variable "name" {
  type = string
}

variable "vm_id" {
  type = number
}

variable "node_name" {
  type = string
}

variable "template_id" {
  type = number
}

variable "ha_enabled" {
  type    = bool
  default = true
}

variable "cpu" {
  type = number
  default = 1
}

variable "memory" {
  type = number
  default = 4096
}

variable "disk_size" {
  type = number
  default = 15
}

variable "mac_address" {
  type = string
}