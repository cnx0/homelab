resource "talos_machine_secrets" "this" {
  talos_version = var.talos_version
}

data "talos_machine_configuration" "mgmt" {
  cluster_name     = "mgmt"
  cluster_endpoint = "https://${var.addr}:6443"
  machine_type     = "controlplane"
  machine_secrets  = talos_machine_secrets.this.machine_secrets

  config_patches = [
    file("${path.module}/template/controlplane.yaml")
  ]
}

data "talos_client_configuration" "this" {
  cluster_name         = "mgmt"
  client_configuration = talos_machine_secrets.this.client_configuration
  endpoints            = [var.addr]
}

resource "talos_machine_configuration_apply" "mgmt" {
  depends_on = [resource.proxmox_virtual_environment_vm.mgmt]

  client_configuration        = talos_machine_secrets.this.client_configuration
  machine_configuration_input = data.talos_machine_configuration.mgmt.machine_configuration
  node                        = var.addr
}

resource "talos_machine_bootstrap" "this" {
  depends_on = [talos_machine_configuration_apply.mgmt]

  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = var.addr
}

data "talos_cluster_health" "available" {
  depends_on = [resource.proxmox_virtual_environment_vm.mgmt, resource.talos_machine_bootstrap.this]

  client_configuration   = talos_machine_secrets.this.client_configuration
  control_plane_nodes    = [var.addr]
  endpoints              = [var.addr]
  skip_kubernetes_checks = true

  timeouts = {
    read = "15m"
  }
}

resource "talos_cluster_kubeconfig" "this" {
  depends_on = [data.talos_cluster_health.available]

  client_configuration = talos_machine_secrets.this.client_configuration
  node                 = var.addr
}
