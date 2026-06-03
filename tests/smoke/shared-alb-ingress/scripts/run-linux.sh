#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST_PATH="${1:-${SCRIPT_DIR}/../manifests/shared-alb-ingress-smoke.yaml}"

ingress_address() {
  kubectl get ingress "$1" -n "$2" -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || true
}

wait_for_ingress_address() {
  local name="$1"
  local namespace="$2"
  local address=""

  for _ in $(seq 1 90); do
    address="$(ingress_address "$name" "$namespace")"
    if [[ -n "$address" ]]; then
      printf '%s\n' "$address"
      return 0
    fi
    sleep 10
  done

  echo "Timed out waiting for ingress address: ${namespace}/${name}" >&2
  return 1
}

wait_for_http_response() {
  local url="$1"

  for _ in $(seq 1 60); do
    if curl -fsS --max-time 5 "$url" | grep -q "Welcome to nginx"; then
      return 0
    fi
    sleep 10
  done

  echo "Timed out waiting for nginx response: ${url}" >&2
  return 1
}

kubectl apply -f "${MANIFEST_PATH}"
kubectl rollout status deployment/shared-alb-service-a -n shared-alb-ingress-smoke-a --timeout=180s
kubectl rollout status deployment/shared-alb-service-b -n shared-alb-ingress-smoke-b --timeout=180s

address_a="$(wait_for_ingress_address shared-alb-service-a shared-alb-ingress-smoke-a)"
address_b="$(wait_for_ingress_address shared-alb-service-b shared-alb-ingress-smoke-b)"

if [[ "$address_a" != "$address_b" ]]; then
  echo "Expected both ingresses to share one ALB, but got different addresses." >&2
  echo "service-a-alb=${address_a}" >&2
  echo "service-b-alb=${address_b}" >&2
  exit 1
fi

kubectl get pods,service,ingress -n shared-alb-ingress-smoke-a -o wide
kubectl get pods,service,ingress -n shared-alb-ingress-smoke-b -o wide

wait_for_http_response "http://${address_a}/service-a"
wait_for_http_response "http://${address_a}/service-b"

echo "shared-alb-dns=${address_a}"
echo "service-a-url=http://${address_a}/service-a"
echo "service-b-url=http://${address_a}/service-b"
echo "shared-alb-ingress-ok"
