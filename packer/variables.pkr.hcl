variable "proxmox_api_username" {
  type    = string
  default = env("PROXMOX_VE_API_USERNAME")
}

variable "proxmox_api_token_secret" {
  type      = string
  sensitive = true
  default   = env("PROXMOX_VE_API_SECRET")
}

variable "node_exporter_version" {
  type = string
}

variable "storage_disk" {
  type = string
}

variable "storage_iso" {
  type = string
}

variable "vm_id" {
  type = number
}

variable "vm_name" {
  type = string
}

variable "iso_url" {
  type = string
}

variable "iso_hash" {
  type = string
}
