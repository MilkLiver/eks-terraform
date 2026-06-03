#!/usr/bin/env bash
set -euo pipefail

environment="dev"
profile=""
region="ap-northeast-1"
local_port="9443"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --environment) environment="${2:-}"; shift 2 ;;
    --profile) profile="${2:-}"; shift 2 ;;
    --region) region="${2:-}"; shift 2 ;;
    --local-port) local_port="${2:-}"; shift 2 ;;
    -h|--help)
      echo "Usage: scripts/platform/destroy.sh [--environment dev] [--profile PROFILE] [--region REGION]"
      exit 0
      ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

export AWS_REGION="$region"
if [[ -n "$profile" ]]; then
  export AWS_PROFILE="$profile"
fi

optional_core_output() {
  terraform -chdir=stacks/core output -raw "$1" 2>/dev/null || true
}

host_from_url() {
  local url="$1"
  local without_scheme="${url#*://}"
  printf '%s\n' "${without_scheme%%/*}"
}

tunnel_pid=""
if terraform -chdir=stacks/core output cluster_endpoint >/dev/null 2>&1; then
  endpoint="$(optional_core_output cluster_endpoint)"
  bastion_id="$(optional_core_output bastion_instance_id)"
  if [[ -n "$endpoint" && -n "$bastion_id" ]]; then
    endpoint_host="$(host_from_url "$endpoint")"
    ssm_tunnel_args=(
      --bastion-instance-id "$bastion_id"
      --eks-endpoint-host "$endpoint_host"
      --local-port "$local_port"
      --region "$region"
    )

    if [[ -n "$profile" ]]; then
      ssm_tunnel_args+=(--profile "$profile")
    fi

    ./scripts/aws/start-eks-ssm-tunnel.sh "${ssm_tunnel_args[@]}" &
    tunnel_pid="$!"
    trap '[[ -n "$tunnel_pid" ]] && kill "$tunnel_pid" 2>/dev/null || true' EXIT
    sleep 10
  fi
fi

./scripts/terraform/run.sh --environment "$environment" --stack addons --action destroy --auto-approve

if [[ -n "$tunnel_pid" ]]; then
  kill "$tunnel_pid" 2>/dev/null || true
  tunnel_pid=""
fi

./scripts/terraform/run.sh --environment "$environment" --stack core --action destroy --auto-approve
