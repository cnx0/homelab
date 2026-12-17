terraform {
  required_providers {
    proxmox = {
      source = "bpg/proxmox"
    }

    talos = {
      source = "siderolabs/talos"
    }
  }
}

resource "proxmox_download_file" "talos_image" {
  content_type = "iso"
  datastore_id = var.storage_images
  node_name    = var.node_name

  url                     = "https://factory.talos.dev/image/71cc5cc2875b24f44fb3235db45df06e3164d4fc117fa125e0b9ba1375782a24/${var.talos_version}/nocloud-amd64.raw.gz"
  file_name               = "talos-nocloud-amd64-${var.talos_version}.img"
  decompression_algorithm = "gz"
}

resource "proxmox_download_file" "talos_image_gpu" {
  content_type = "iso"
  datastore_id = var.storage_images
  node_name    = var.node_name

  url                     = "https://factory.talos.dev/image/c21fe6ab53999ddf284e2fead08c128b2bd5cec8788deb21b3684f6bf479cab7/${var.talos_version}/nocloud-amd64.raw.gz"
  file_name               = "talos-nocloud-amd64-${var.talos_version}-gpu.img"
  decompression_algorithm = "gz"
}

resource "proxmox_virtual_environment_vm" "template" {
  name      = "talos-template-${var.talos_version}"
  tags      = ["talos"]
  node_name = var.node_name
  vm_id     = var.template_vm_id

  template = true

  cpu {
    cores = var.cores
    type  = "host"
  }

  memory {
    dedicated = var.memory
  }

  disk {
    datastore_id = var.storage_disks
    file_id      = proxmox_download_file.talos_image.id
    discard      = "on"
    ssd          = true
    interface    = "scsi0"
    size         = var.disk_size
  }

  efi_disk {
    datastore_id = var.storage_efi
  }

  network_device {
    bridge = var.interface
  }

  operating_system {
    type = "l26"
  }

  machine = "q35"
  bios    = "ovmf"

  agent {
    enabled = true
  }
}

resource "proxmox_virtual_environment_vm" "template-gpu" {
  count = var.gpu ? 1 : 0

  name      = "talos-template-${var.talos_version}-gpu"
  tags      = ["talos"]
  node_name = var.node_name
  vm_id     = var.template_vm_id + 1

  template = true

  cpu {
    cores = var.cores
    type  = "host"
  }

  memory {
    dedicated = var.memory
  }

  disk {
    datastore_id = var.storage_disks
    file_id      = proxmox_download_file.talos_image_gpu.id
    discard      = "on"
    ssd          = true
    interface    = "scsi0"
    size         = var.disk_size
  }

  efi_disk {
    datastore_id = var.storage_efi
  }

  network_device {
    bridge = var.interface
  }

  operating_system {
    type = "l26"
  }

  machine = "q35"
  bios    = "ovmf"

  agent {
    enabled = true
  }

  hostpci {
    device  = "hostpci0"
    mapping = var.gpu_name
  }
}


resource "proxmox_virtual_environment_vm" "mgmt" {
  name      = var.vm_name
  tags      = ["talos", "mgmt"]
  node_name = var.node_name
  vm_id     = var.vm_id

  started         = true
  stop_on_destroy = true

  clone {
    vm_id = proxmox_virtual_environment_vm.template.id
  }

  cpu {
    cores = var.cores
    type  = "host"
  }

  memory {
    dedicated = var.memory
  }

  disk {
    datastore_id = var.storage_disks
    discard      = "on"
    ssd          = true
    interface    = "scsi0"
    size         = var.disk_size
  }

  network_device {
    bridge  = var.interface
    vlan_id = var.vlan_id
  }

  operating_system {
    type = "l26"
  }

  agent {
    enabled = true
  }

  initialization {
    datastore_id = var.storage_cloudinit
    ip_config {
      ipv4 {
        address = "${var.addr}/24"
        gateway = var.gateway
      }
    }
    dns {
      servers = [var.dns_server]
      domain  = var.dns_domain
    }
  }
}
