#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST_PATH="${1:-${SCRIPT_DIR}/../manifests/storageclass-pv-smoke.yaml}"

kubectl apply -f "${MANIFEST_PATH}"
kubectl wait --for=condition=Ready pod/gp3-storage-smoke-writer -n storageclass-smoke-test --timeout=300s
kubectl wait --for=condition=Ready pod/efs-storage-smoke-writer -n storageclass-smoke-test --timeout=300s
kubectl get pvc,pv,pods -n storageclass-smoke-test -o wide
kubectl logs gp3-storage-smoke-writer -n storageclass-smoke-test
kubectl logs efs-storage-smoke-writer -n storageclass-smoke-test
