#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST_PATH="${1:-${SCRIPT_DIR}/../manifests/parameter-store-pod-identity-smoke.yaml}"

kubectl apply -f "${MANIFEST_PATH}"
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/parameter-store-reader-smoke -n parameter-store-smoke-test --timeout=180s
kubectl logs parameter-store-reader-smoke -n parameter-store-smoke-test
