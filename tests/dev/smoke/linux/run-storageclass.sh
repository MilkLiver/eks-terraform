#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST_PATH="${1:-${SCRIPT_DIR}/../manifests/storageclass.yaml}"

kubectl apply -f "${MANIFEST_PATH}"
kubectl wait --for=condition=Ready pod/gp3-smoke-writer -n storage-smoke-test --timeout=300s
kubectl wait --for=condition=Ready pod/efs-smoke-writer -n storage-smoke-test --timeout=300s
kubectl get pvc,pv,pods -n storage-smoke-test -o wide
kubectl logs gp3-smoke-writer -n storage-smoke-test
kubectl logs efs-smoke-writer -n storage-smoke-test
