locals {
  config = yamldecode(file("${path.module}/../config/vars.yaml"))
}

variable "vm_defaults" {
  type = object({
    private_key       = string
    storage_disks     = string
    storage_cloudinit = string
    storage_images    = string
    storage_efi       = string
    storage_backup    = string
    backup_schedule   = string
    interface         = string
    gateway           = string
    dns_server        = string
    clone_id          = number
    ssh_keys          = list(string)
    username          = string
  })
}

variable "vms" {
  type = map(object({
    vm_id     = number
    memory    = number
    disk_size = number
    cores     = number
    addr      = string
    vlan_id   = optional(number)
  }))
}

variable "talos" {
  type = object({
    vm_name     = string
    vm_id       = number
    memory      = number
    disk_size   = number
    cores       = number
    addr        = string
    vlan_id     = optional(number)
    template_id = number
    gpu         = bool
    gpu_name    = string

    version = string
  })
}

variable "lxcs" {
  type = map(object({
    vm_id     = number
    memory    = number
    disk_size = number
    cores     = number
    addr      = string
    vlan_id   = optional(number)
  }))
}

variable "cloudflare" {
  type = object({
    ip = string
  })
}
