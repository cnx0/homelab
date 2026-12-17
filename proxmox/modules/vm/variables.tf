variable "node_name" {
  type = string
}

variable "vm_id" {
  type = number
}

variable "vm_name" {
  type = string
}

variable "storage_disks" {
  type = string
}

variable "storage_cloudinit" {
  type = string
}

variable "storage_efi" {
  type = string
}

variable "interface" {
  type = string
}

variable "memory" {
  type = number
}

variable "cores" {
  type = number
}

variable "addr" {
  type = string
}

variable "dns_domain" {
  type = string
}

variable "dns_server" {
  type = string
}

variable "vlan_id" {
  type = number
}

variable "gateway" {
  type = string
}

variable "clone_id" {
  type = number
}

variable "disk_size" {
  type = number
}

variable "ssh_keys" {
  type = list(string)
}

variable "username" {
  type = string
}
