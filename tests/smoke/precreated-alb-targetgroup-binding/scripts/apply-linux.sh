#!/usr/bin/env bash
set -euo pipefail

environment="dev"
profile=""
region="ap-northeast-1"
plan_file="tfplan"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --environment) environment="${2:-}"; shift 2 ;;
    --profile) profile="${2:-}"; shift 2 ;;
    --region) region="${2:-}"; shift 2 ;;
    --plan-file) plan_file="${2:-}"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

[[ -n "$profile" ]] && export AWS_PROFILE="$profile"
export AWS_REGION="$region"

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/../../../.." && pwd)"
fixture_root="$script_dir/../terraform"
var_file="$script_dir/../tfvars/$environment.tfvars"

tmp_root="$repo_root/.tmp"
mkdir -p "$tmp_root"
export TF_CLI_CONFIG_FILE="$tmp_root/terraformrc"
export TEMP="$tmp_root"
export TMP="$tmp_root"

printf 'Applying pre-created ALB smoke fixture from %s\n' "$fixture_root"
terraform -chdir="$fixture_root" init
terraform -chdir="$fixture_root" validate
terraform -chdir="$fixture_root" plan -out="$plan_file" -var-file="$var_file"
terraform -chdir="$fixture_root" apply "$plan_file"
