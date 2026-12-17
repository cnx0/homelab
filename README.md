# Homelab

# Variables
```yaml
global:
  domain: example.com
  dns_domain: int.example.com
  root_password: some-root-password-for-packer-vm
  proxmox:
    node: pve
    host_ip: 203.0.113.2
    vlan_id: 10
```

# Environment Variables
```text
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
GITHUB_TOKEN
SOPS_AGE_KEY_FILE
CLOUDFLARE_API_TOKEN
```

## Flux bootstrap

`make deploy` runs `make flux-apply` after Cluster API reports both clusters
available. For an existing installation, run `make flux-core` or `make flux-dev`
with the corresponding `core.kubeconfig` or `dev.kubeconfig` in the repository root.

Before the first sync, ensure the manifests are available on the `main` branch
configured in each `flux/clusters/<cluster>/instance.yaml`. The current HTTPS
source assumes anonymous read access. Keep the Age identity and local
`config/vars.yaml` out of Git.

```sh
export SOPS_AGE_KEY_FILE="$HOME/.config/sops/age/keys.txt"
make flux-apply
```

The script uses Bash, kubectl and Python 3 with PyYAML. It waits for the
Flux Operator installed by Cluster API, then applies two Secrets in
`flux-system`. The `sops-age` Secret contains the identity file as
`age.agekey`. The `cluster-settings` Secret receives only `global.domain`
as `cluster_subdomain`. Both clusters receive the same identity file.

The script applies the local FluxInstance, waits for the instance, GitRepository
and root Kustomization to become ready, then lists child Kustomizations.
`FLUX_WAIT_TIMEOUT` defaults to `30m` per wait. Application rollouts continue
asynchronously. The Flux Operator HelmRelease in the apps tree is suspended
because Cluster API owns the operator.

The dev cluster starts with shared CRDs. To enable further stages, add the
directories referenced by `spec.path` and remove `suspend: true` from the
corresponding files in `flux/clusters/dev` in dependency order
(`controllers`, `configs`, `datastores`, `apps`).
