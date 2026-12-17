#!/usr/bin/env bash
set -euo pipefail

: "${PVE_SSH:?Set PVE_SSH to the Proxmox SSH destination, e.g. root@pve}"
case "${PVE_ACCOUNT:-terraform}" in
    capmox) exec bash scripts/cluster-api.sh "$PVE_SSH" ;;
    terraform) ;;
    *) echo 'PVE_ACCOUNT must be terraform or capmox' >&2; exit 1 ;;
esac

if [[ -L .env || ( -e .env && ! -f .env ) ]]; then
    echo '.env must be a regular file, not a symlink' >&2
    exit 1
fi
umask 077
if [[ -f .env ]]; then
    if grep -Eq '^[[:space:]]*(export[[:space:]]+)?PROXMOX_VE_API_(TOKEN|USERNAME|SECRET)=' .env; then
        echo '.env already contains credentials for terraform' >&2
        exit 1
    fi
    chmod 600 .env
fi

credentials=$(ssh -T -- "$PVE_SSH" bash -s -- terraform < scripts/proxmox-user-add.sh)
: "${credentials:?Proxmox script returned no credentials}"
printf '\n%s\n' "$credentials" >> .env
