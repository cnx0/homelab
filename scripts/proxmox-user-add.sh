#!/bin/bash

set -euo pipefail

account=${1:-terraform}
case "$account" in
    terraform)
        username=provider@pve
        token_name=deploy
        ;;
    capmox)
        username=capmox@pve
        token_name=capi
        ;;
    *)
        printf 'Usage: %s [terraform|capmox]\n' "$0" >&2
        exit 1
        ;;
esac
token_id="${username}!${token_name}"

for dependency in pveum jq; do
    if ! command -v "$dependency" >/dev/null; then
        printf '%s is required on the Proxmox node\n' "$dependency" >&2
        exit 1
    fi
done

# Keep stdout available for the environment file written by the SSH client.
if [[ "$account" == terraform ]]; then
    pveum roleadd Terraform -privs "Datastore.Audit Datastore.Allocate Datastore.AllocateSpace Datastore.AllocateTemplate Sys.Audit Sys.Modify VM.Allocate VM.Clone VM.Audit VM.Console VM.PowerMgmt VM.Config.CDROM VM.Config.CPU VM.Config.Disk VM.Config.HWType VM.Config.Memory VM.Config.Network VM.Config.Options VM.Config.Cloudinit VM.GuestAgent.Audit Pool.Audit Pool.Allocate SDN.Use Mapping.Use" >&2
    pveum user add "$username" >&2
    pveum aclmod / -user "$username" -role Terraform >&2
    pveum aclmod /storage/nas -user "$username" -role Terraform >&2
else
    roles=$(pveum role list --output-format json)
    capmox_privs=$(jq -er '
        ["PVEVMAdmin", "PVEAuditor", "PVEDatastoreUser", "PVEDatastoreAdmin", "PVESDNUser", "PVEMappingUser"] as $required
        | [.[] | select(.roleid as $id | $required | index($id))] as $roles
        | if ($roles | length) != ($required | length) then error("Missing built-in CAPMOX role") else $roles end
        | [.[].privs | split(",")[] | select(length > 0)] | unique | join(" ")
        | select(length > 0)
    ' <<< "$roles")
    if jq -e 'any(.[]; .roleid == "CAPMOX")' <<< "$roles" >/dev/null; then
        pveum rolemod CAPMOX -privs "$capmox_privs" >&2
    else
        pveum roleadd CAPMOX -privs "$capmox_privs" >&2
    fi
    user_exists=$(pveum user list --output-format json |
        jq -r --arg username "$username" 'any(.[]; .userid == $username)')
    if [[ "$user_exists" == false ]]; then
        pveum user add "$username" >&2
    fi
    pveum aclmod / -user "$username" -role CAPMOX >&2
fi

token_value=$(pveum user token add "$username" "$token_name" --privsep 0 --output-format json |
    jq -er '.value | strings | select(length > 0) | @sh')
if [[ "$account" == terraform ]]; then
    printf 'PROXMOX_VE_API_TOKEN=%s\nPROXMOX_VE_API_USERNAME=%s\nPROXMOX_VE_API_SECRET=%s\n' \
        "'${token_id}'=${token_value}" "'${token_id}'" "$token_value"
else
    printf 'PROXMOX_TOKEN=%s\nPROXMOX_SECRET=%s\n' "'${token_id}'" "$token_value"
fi
