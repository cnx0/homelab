terraform {
  required_providers {
    proxmox = {
      source = "bpg/proxmox"
    }
  }
}

resource "proxmox_download_file" "debian" {
  content_type       = "vztmpl"
  datastore_id       = var.storage_images
  node_name          = var.node_name
  url                = "https://download.proxmox.com/images/system/debian-13-standard_13.6-1_amd64.tar.zst"
  checksum           = "4c0c27ca6ceab5ef0b84db57825a00f26157ef1854bafe97297813e1cbe8ecb8cc9c453cab6b3b0efe1ba193a50c47ece1e41d950e411b8730b835b71e9e754b"
  checksum_algorithm = "sha512"
}

resource "proxmox_virtual_environment_container" "this" {
  node_name     = var.node_name
  vm_id         = var.vm_id
  start_on_boot = true

  cpu {
    cores = var.cores
  }

  memory {
    dedicated = var.memory
  }

  unprivileged = true
  operating_system {
    template_file_id = proxmox_download_file.debian.id
    type             = "debian"
  }

  initialization {
    hostname = var.vm_name
    ip_config {
      ipv4 {
        address = var.addr
        gateway = var.gateway
      }
    }
    dns {
      servers = [var.dns_server]
      domain  = var.dns_domain
    }
    user_account {
      keys = var.ssh_keys
    }
  }

  network_interface {
    name    = "veth0"
    bridge  = var.interface
    vlan_id = var.vlan_id
  }

  disk {
    datastore_id = var.storage_disks
    size         = var.disk_size
  }
}
