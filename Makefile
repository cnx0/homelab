.DEFAULT_GOAL := help

PACKER_DIR := packer
TF_DIR := proxmox

PACKER_VARS ?= default.pkrvars.hcl
TF_VARS ?= core.tfvars
TF_BACKEND ?= core.config
TF_BUCKET ?= $(shell yq -r '.global.terraform.bucket' config/vars.yaml)
CAPI_KUBECONFIG ?= kubeconfig
CAPI_CLUSTERCTL_CONFIG ?= cluster-api/clusterctl.local.yaml
CAPI_WAIT_TIMEOUT ?= 20m
CAPI_INIT_PAUSE ?= 30
CAPI_DEPLOY_PAUSE ?= 10
CAPI_KUBECTL = kubectl --kubeconfig "$(CAPI_KUBECONFIG)" --namespace default

TF = terraform -chdir="$(TF_DIR)"
CAPI_WAIT = $(CAPI_KUBECTL) wait --timeout="$(CAPI_WAIT_TIMEOUT)"
CAPI_ADDONS = -f cluster-api/resources/cni.yaml -f cluster-api/resources/flux-operator.yaml

# Keep ordered stages sequential even with make -j.
.NOTPARALLEL: check deploy cluster-api-apply flux-apply
.PHONY: flux-apply flux-core flux-dev
.PHONY: help check check-fmt packer-init packer-validate packer-build get-talosconfigs \
        tf-init tf-validate tf-apply proxmox-user-add ansible-check ansible-apply get-configs \
        deploy cluster-api-apply cluster-api-check cluster-api-init cluster-api-pause \
        cluster-api-core cluster-api-dev cluster-api-addons cluster-api-wait cluster-api-autoscaler

help:
	@awk -F ':.*## ' '/^[a-z-]+:.*## / {printf "%-23s %s\n", $$1, $$2}' $(firstword $(MAKEFILE_LIST))

deploy: tf-init tf-apply get-configs ansible-apply cluster-api-apply flux-apply ## Deploy infrastructure, both clusters and Flux

check: check-fmt packer-validate tf-validate ansible-check ## Check formatting and validate configurations

check-fmt:
	cd "$(PACKER_DIR)" && packer fmt -check -recursive .
	$(TF) fmt -check -recursive

packer-init: ## Install Packer plugins
	cd "$(PACKER_DIR)" && packer init .

packer-validate: ## Validate Packer configuration
	cd "$(PACKER_DIR)" && packer validate -var-file="$(PACKER_VARS)" .

packer-build: ## Build the Packer image
	cd "$(PACKER_DIR)" && packer build -var-file="$(PACKER_VARS)" .

tf-init: ## Initialize Terraform backend and providers
	$(TF) init -backend-config="$(TF_BACKEND)" \
		-backend-config="bucket=$(TF_BUCKET)"

tf-validate: ## Validate Terraform configuration
	$(TF) validate

tf-apply: ## Apply infrastructure changes
	$(TF) apply -var-file="$(TF_VARS)"

proxmox-user-add: ## Create credentials via SSH (PVE_SSH=user@host, PVE_ACCOUNT=terraform|capmox)
	@bash scripts/create-proxmox-account.sh

ansible-check: ## Check Ansible playbook syntax
	cd ansible && ansible-playbook --syntax-check playbooks/site.yml

ansible-apply: ## Apply Ansible playbook
	cd ansible && ANSIBLE_CONFIG=./ansible.cfg ansible-playbook playbooks/site.yml --ask-vault-pass

get-configs: ## Export management Kubernetes and Talos configs
	bash scripts/save-config.sh kubeconfig $(TF) output -raw kubeconfig
	bash scripts/save-config.sh talosconfig $(TF) output -raw talosconfig

define export_talosconfig
	$(CAPI_WAIT) --for=create secret/$(1)-talosconfig
	bash scripts/save-config.sh $(1).talosconfig $(CAPI_KUBECTL) get secret/$(1)-talosconfig \
		-o go-template='{{index .data "talosconfig" | base64decode}}'
endef

get-talosconfigs: ## Export core and dev Talos configs from the management cluster
	$(call export_talosconfig,core)
	$(call export_talosconfig,dev)

cluster-api-apply: cluster-api-init cluster-api-core cluster-api-pause cluster-api-dev cluster-api-wait ## Initialize providers and addons, deploy core then dev

cluster-api-pause:
	@echo "Pausing $(CAPI_DEPLOY_PAUSE)s before deploying dev"
	sleep "$(CAPI_DEPLOY_PAUSE)"

cluster-api-check:
	@test -s "$(CAPI_KUBECONFIG)" || { printf '%s\n' 'Management kubeconfig is missing. Run make get-configs or set CAPI_KUBECONFIG.' >&2; exit 1; }
	@if [ "$(CAPI_KUBECONFIG)" -ef core.kubeconfig ] || [ "$(CAPI_KUBECONFIG)" -ef dev.kubeconfig ]; then \
		printf '%s\n' 'The management kubeconfig must be separate from core.kubeconfig and dev.kubeconfig.' >&2; exit 1; \
	fi
	@test -s "$(CAPI_CLUSTERCTL_CONFIG)" || { echo 'Missing clusterctl config. Run make proxmox-user-add PVE_ACCOUNT=capmox PVE_SSH=root@pve or set CAPI_CLUSTERCTL_CONFIG.' >&2; exit 1; }

cluster-api-init: cluster-api-check ## Install providers, addons, storage IP pool and RBAC
	clusterctl init --config "$(CAPI_CLUSTERCTL_CONFIG)" --kubeconfig "$(CAPI_KUBECONFIG)" \
		--infrastructure proxmox --ipam in-cluster --control-plane talos --bootstrap talos \
		--addon helm --wait-providers
	@echo "Waiting $(CAPI_INIT_PAUSE)s for Cluster API webhooks"
	sleep "$(CAPI_INIT_PAUSE)"
	$(CAPI_KUBECTL) apply $(CAPI_ADDONS)
	$(CAPI_KUBECTL) apply -f cluster-api/storage-ip-pool.yaml
	$(CAPI_KUBECTL) apply -f cluster-api/resources/autoscaler-rbac.yaml

cluster-api-core: ## Deploy core and export its Kubernetes and Talos configs
cluster-api-dev: ## Deploy dev and export its Kubernetes and Talos configs
cluster-api-core cluster-api-dev: cluster-api-%: cluster-api-check
	$(CAPI_KUBECTL) apply -f cluster-api/$*.yaml
	$(CAPI_WAIT) --for=condition=ControlPlaneInitialized clusters.cluster.x-k8s.io/$*
	$(CAPI_WAIT) --for=create secret/$*-kubeconfig
	bash scripts/save-config.sh $*.kubeconfig clusterctl get kubeconfig "$*" \
		--config "$(CAPI_CLUSTERCTL_CONFIG)" --kubeconfig "$(CAPI_KUBECONFIG)" --namespace default
	$(call export_talosconfig,$*)

cluster-api-addons: cluster-api-check ## Apply Cilium and Flux Operator
	$(CAPI_KUBECTL) apply $(CAPI_ADDONS)

cluster-api-wait: cluster-api-check ## Wait for both clusters to become available
	$(CAPI_WAIT) --for=condition=Available clusters.cluster.x-k8s.io/core clusters.cluster.x-k8s.io/dev

cluster-api-autoscaler: cluster-api-check ## Install optional autoscalers for both clusters
	@set -eu; \
	for cluster in core dev; do \
		release=autoscaler; \
		if [ "$$cluster" = dev ]; then release=autoscaler-dev; fi; \
		helm upgrade --install "$$release" cluster-autoscaler \
			--repo https://kubernetes.github.io/autoscaler --version 9.60.0 \
			--set-string image.tag=v1.36.2 \
			--kubeconfig "$(CAPI_KUBECONFIG)" --namespace default \
			--wait -f "cluster-api/resources/autoscaler-$$cluster.yaml"; \
	done

flux-apply: flux-core flux-dev ## Bootstrap Flux on core and dev

flux-core: ## Bootstrap Flux on core
flux-dev: ## Bootstrap Flux on dev
flux-core flux-dev: flux-%:
	bash scripts/flux-bootstrap.sh "$*"
