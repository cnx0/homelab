#!/usr/bin/env bash
set -euo pipefail

cluster=${1:?cluster name required}
kubectl_mgmt=(kubectl --kubeconfig "${2:?management kubeconfig required}" --namespace default)
cp=$("${kubectl_mgmt[@]}" get taloscontrolplane "capi-$cluster-cp" -o jsonpath='{.spec.replicas}')
workers=$("${kubectl_mgmt[@]}" get machinedeployment "capi-$cluster-worker" -o jsonpath='{.spec.replicas}')

while true; do
    ids=$("${kubectl_mgmt[@]}" get machines.cluster.x-k8s.io,proxmoxmachines.infrastructure.cluster.x-k8s.io -o json |
        jq -r --arg cluster "$cluster" --argjson cp "$cp" --argjson workers "$workers" '
            [.items[] | select(.metadata.deletionTimestamp == null)] as $active |
            INDEX($active[] | select(.kind == "ProxmoxMachine" and .status.initialization.provisioned == true); .metadata.name) as $vms |
            [$active[] | select(.kind == "Machine" and .spec.clusterName == $cluster)] as $machines |
            [$machines[] | select(.metadata.labels | has("cluster.x-k8s.io/control-plane"))] as $control |
            [$machines[] | select(.metadata.labels["cluster.x-k8s.io/deployment-name"] == ("capi-" + $cluster + "-worker"))] as $pool |
            select(($control | length) == $cp and ($pool | length) == $workers) |
            [($control + $pool)[] | $vms[.spec.infrastructureRef.name].spec.virtualMachineID | numbers | select(. > 0)] |
            unique | select(length == ($cp + $workers)) | join(", ")
        ')
    if [[ -n "$ids" ]]; then
        printf '%s VMIDs: %s\n' "$cluster" "$ids"
        break
    fi
    printf 'Waiting for %s control plane and %s worker VMs in %s...\n' "$cp" "$workers" "$cluster"
    sleep 5
done
