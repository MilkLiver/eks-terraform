#!/usr/bin/env bash
set -euo pipefail

environment="dev"
profile=""
region="ap-northeast-1"
local_port="9443"
skip_smoke_cleanup="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --environment) environment="${2:-}"; shift 2 ;;
    --profile) profile="${2:-}"; shift 2 ;;
    --region) region="${2:-}"; shift 2 ;;
    --local-port) local_port="${2:-}"; shift 2 ;;
    --skip-smoke-cleanup) skip_smoke_cleanup="true"; shift ;;
    -h|--help)
      echo "Usage: scripts/platform/destroy-all.sh [--environment dev] [--profile PROFILE] [--region REGION] [--skip-smoke-cleanup]"
      exit 0
      ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

[[ -n "$profile" ]] && export AWS_PROFILE="$profile"
export AWS_REGION="$region"

if [[ "$skip_smoke_cleanup" != "true" ]]; then
  ./scripts/smoke/cleanup-all.sh --environment "$environment" --region "$region" ${profile:+--profile "$profile"} || true
fi

./scripts/platform/destroy.sh --environment "$environment" --region "$region" --local-port "$local_port" ${profile:+--profile "$profile"}
