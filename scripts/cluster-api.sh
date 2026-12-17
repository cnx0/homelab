#!/usr/bin/env bash
set -euo pipefail
umask 077

config=cluster-api/clusterctl.local.yaml
providers=cluster-api/clusterctl.yaml
if [[ -e "$config" || -L "$config" ]]; then
    echo "$config already exists. Refusing to overwrite credentials." >&2
    exit 1
fi
url=${PROXMOX_URL:-https://${PROXMOX_NODE_IP:-${PACKER_PROXMOX_API_IP:-}}:8006}
if [[ ! "$url" =~ ^https://[a-zA-Z0-9.-]+(:[0-9]+)?/?$ ]]; then
    echo 'Set PROXMOX_URL to the HTTPS endpoint of the Proxmox API.' >&2
    exit 1
fi

tmp=$(mktemp "$config.XXXXXX")
trap 'rm -f -- "$tmp"' EXIT
cat "$providers" > "$tmp"
if [[ $# -eq 1 ]]; then
    credentials=$(ssh -T -- "$1" bash -s -- capmox < scripts/proxmox-user-add.sh)
else
    credentials=$(cat)
fi

# Read the two quoted assignments from proxmox-user-add.sh without executing them.
token=$(sed -n "s/^PROXMOX_TOKEN='\([^']*\)'$/\1/p" <<<"$credentials")
secret=$(sed -n "s/^PROXMOX_SECRET='\([^']*\)'$/\1/p" <<<"$credentials")
if [[ "$token" != 'capmox@pve!capi' || ! "$secret" =~ ^[a-zA-Z0-9-]+$ ]]; then
    echo 'Invalid CAPMOX token or secret.' >&2
    exit 1
fi
printf '\nPROXMOX_URL: "%s"\nPROXMOX_TOKEN: "%s"\nPROXMOX_SECRET: "%s"\n' \
    "$url" "$token" "$secret" >> "$tmp"
ln -- "$tmp" "$config"
echo "Created $config"
