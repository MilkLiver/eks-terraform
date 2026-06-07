#!/usr/bin/env bash
set -euo pipefail

environment="dev"
profile=""
region="ap-northeast-1"
kubeconfig=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --environment) environment="${2:-}"; shift 2 ;;
    --profile) profile="${2:-}"; shift 2 ;;
    --region) region="${2:-}"; shift 2 ;;
    --kubeconfig) kubeconfig="${2:-}"; shift 2 ;;
    -h|--help)
      echo "Usage: scripts/smoke/cleanup-all.sh [--environment dev] [--profile PROFILE] [--region REGION] [--kubeconfig PATH]"
      exit 0
      ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

[[ -n "$profile" ]] && export AWS_PROFILE="$profile"
export AWS_REGION="$region"
[[ -n "$kubeconfig" ]] && export KUBECONFIG="$kubeconfig"

cleanup_test() {
  local test_name="$1"
  ./scripts/smoke/run.sh --environment "$environment" --test "$test_name" --action cleanup || true
}

echo "Cleaning Kubernetes smoke resources..."
for test_name in ingress shared-alb-ingress precreated-alb-targetgroup-binding storageclass parameter-store pod-identity-role; do
  cleanup_test "$test_name"
done

echo "Destroying smoke Terraform fixtures..."
./tests/smoke/precreated-alb-targetgroup-binding/scripts/destroy-linux.sh --environment "$environment" --region "$region" ${profile:+--profile "$profile"} || true
./tests/smoke/pod-identity-fixtures/scripts/destroy-linux.sh --environment "$environment" --region "$region" ${profile:+--profile "$profile"} || true

echo "Cleaning retained smoke PVs and EFS access points when discoverable..."
if command -v kubectl >/dev/null 2>&1; then
  kubectl get pv -o jsonpath='{range .items[?(@.spec.claimRef.namespace=="storageclass-smoke-test")]}{.metadata.name}{" "}{.spec.csi.volumeHandle}{"\n"}{end}' 2>/dev/null |
    while read -r pv_name volume_handle; do
      [[ -z "${pv_name:-}" ]] && continue
      kubectl delete pv "$pv_name" --ignore-not-found=true || true
      if [[ "${volume_handle:-}" =~ (fsap-[a-z0-9]+) ]]; then
        aws efs delete-access-point --region "$region" --access-point-id "${BASH_REMATCH[1]}" 2>/dev/null || true
      fi
    done
fi

echo "Smoke cleanup completed."
