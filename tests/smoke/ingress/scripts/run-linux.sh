#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST_PATH="${1:-${SCRIPT_DIR}/../manifests/nginx-ingress-smoke.yaml}"

kubectl apply -f "${MANIFEST_PATH}"
kubectl rollout status deployment/nginx-ingress-smoke -n ingress-smoke-test --timeout=180s
kubectl get pods,service,ingress -n ingress-smoke-test -o wide
