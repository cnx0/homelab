#!/usr/bin/env bash
set -euo pipefail

cluster=${1:?expected core or dev}
case "$cluster" in
    core|dev) ;;
    *) echo 'Expected core or dev' >&2; exit 1 ;;
esac
: "${SOPS_AGE_KEY_FILE:?Set SOPS_AGE_KEY_FILE to the private Age key file}"
instance="flux/clusters/$cluster/instance.yaml"
for file in "$cluster.kubeconfig" "$instance" config/vars.yaml "$SOPS_AGE_KEY_FILE"; do
    if [[ ! -f "$file" || ! -r "$file" || ! -s "$file" ]]; then
        echo "Missing, empty or unreadable file: $file" >&2
        exit 1
    fi
done

python=python3
if ! python3 -c 'import yaml' 2>/dev/null; then python=/usr/bin/python3; fi
domain=$("$python" - <<'PY'
import sys
import yaml

try:
    with open('config/vars.yaml') as stream:
        domain = yaml.safe_load(stream)['global']['cloudflare']['domain']
except (yaml.YAMLError, KeyError, TypeError):
    sys.exit('Cannot read global.domain from config/vars.yaml')
if not isinstance(domain, str) or not domain.strip():
    sys.exit('Empty global.domain in config/vars.yaml')
print(domain.strip())
PY
)

k=(kubectl --kubeconfig "$cluster.kubeconfig" --namespace flux-system)
timeout=${FLUX_WAIT_TIMEOUT:-30m}
wait_for() {
    "${k[@]}" wait --timeout="$timeout" --for="$1" "$2"
}

echo "Waiting for Flux Operator on $cluster"
wait_for create deployment/flux-operator
"${k[@]}" rollout status deployment/flux-operator --timeout="$timeout"
wait_for condition=Established crd/fluxinstances.fluxcd.controlplane.io

# Pipe credentials directly to the API, without a local Secret manifest.
apply_secret() {
    "${k[@]}" create secret generic "$@" --dry-run=client -o yaml |
        "${k[@]}" apply --server-side --field-manager=homelab-bootstrap -f -
}
apply_secret sops-age --from-file="age.agekey=$SOPS_AGE_KEY_FILE"
printf '%s' "$domain" | apply_secret cluster-settings --from-file=cluster_subdomain=/dev/stdin

"${k[@]}" apply -f "$instance"
wait_for condition=Ready fluxinstances.fluxcd.controlplane.io/flux
for resource in gitrepositories.source.toolkit.fluxcd.io kustomizations.kustomize.toolkit.fluxcd.io; do
    wait_for create "$resource/flux-system"
    wait_for condition=Ready "$resource/flux-system"
done
"${k[@]}" get kustomizations.kustomize.toolkit.fluxcd.io
