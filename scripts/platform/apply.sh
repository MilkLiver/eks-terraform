#!/usr/bin/env bash
set -euo pipefail

environment="dev"
profile=""
region="ap-northeast-1"
plan_file="tfplan"
local_port="9443"
skip_addons="false"
confirm_production="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --environment) environment="${2:-}"; shift 2 ;;
    --profile) profile="${2:-}"; shift 2 ;;
    --region) region="${2:-}"; shift 2 ;;
    --plan-file) plan_file="${2:-}"; shift 2 ;;
    --local-port) local_port="${2:-}"; shift 2 ;;
    --skip-addons) skip_addons="true"; shift ;;
    --confirm-production) confirm_production="true"; shift ;;
    -h|--help)
      echo "Usage: scripts/platform/apply.sh [--environment dev|uat|prod] [--profile PROFILE] [--region REGION] [--skip-addons] [--confirm-production]"
      exit 0
      ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done

export AWS_REGION="$region"
if [[ -n "$profile" ]]; then
  export AWS_PROFILE="$profile"
fi

case "$environment" in
  dev|uat|prod)
    ;;
  *)
    echo "Unknown environment: $environment" >&2
    exit 2
    ;;
esac

if [[ "$environment" == "prod" && "$confirm_production" != "true" ]]; then
  echo "Production apply requires --confirm-production." >&2
  exit 2
fi

core_output() {
  terraform -chdir=stacks/core output -raw "$1"
}

optional_core_output() {
  terraform -chdir=stacks/core output -raw "$1" 2>/dev/null || true
}

host_from_url() {
  local url="$1"
  local without_scheme="${url#*://}"
  printf '%s\n' "${without_scheme%%/*}"
}

./scripts/terraform/run.sh --environment "$environment" --stack core --action init
./scripts/terraform/run.sh --environment "$environment" --stack core --action validate
./scripts/terraform/run.sh --environment "$environment" --stack core --action plan --plan-file "$plan_file"
core_apply_args=(--environment "$environment" --stack core --action apply --plan-file "$plan_file")
if [[ "$confirm_production" == "true" ]]; then
  core_apply_args+=(--confirm-production)
fi
./scripts/terraform/run.sh "${core_apply_args[@]}"

if [[ "$skip_addons" == "true" ]]; then
  echo "Core apply completed. Addons apply skipped."
  exit 0
fi

cluster_name="$(core_output cluster_name)"
project="$(core_output project)"
project_id="$(optional_core_output project_id)"
vpc_id="$(core_output vpc_id)"
oidc_arn="$(core_output cluster_oidc_provider_arn)"
oidc_url="$(core_output cluster_oidc_provider_url)"
efs_id="$(core_output efs_file_system_id)"
endpoint="$(core_output cluster_endpoint)"
endpoint_host="$(host_from_url "$endpoint")"
bastion_id="$(core_output bastion_instance_id)"
admin_role="$(optional_core_output cluster_admin_role_arn)"

generated_tfvars="environments/$environment/addons.generated.tfvars"
mkdir -p "$(dirname "$generated_tfvars")"
cat > "$generated_tfvars" <<EOF
cluster_name              = "$cluster_name"
vpc_id                    = "$vpc_id"
cluster_oidc_provider_arn = "$oidc_arn"
cluster_oidc_provider_url = "$oidc_url"
efs_file_system_id        = "$efs_id"

kubernetes_api_endpoint_override = "https://127.0.0.1:$local_port"
kubernetes_api_skip_tls_verify   = true
EOF

if [[ -n "$project_id" && "$project_id" != "None" && "$project_id" != "null" ]]; then
  temp_tfvars="$(mktemp)"
  awk -v project_id="$project_id" '
    NR == 1 && !done {
      print "project_id  = \"" project_id "\""
      done = 1
    }
    { print }
  ' "$generated_tfvars" > "$temp_tfvars"
  mv "$temp_tfvars" "$generated_tfvars"
fi

if [[ -n "$admin_role" && "$admin_role" != "None" ]]; then
  printf 'kubernetes_auth_role_arn         = "%s"\n' "$admin_role" >> "$generated_tfvars"
fi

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
trap 'kill "$tunnel_pid" 2>/dev/null || true' EXIT
sleep 10

./scripts/terraform/run.sh --environment "$environment" --stack addons --action init
./scripts/terraform/run.sh --environment "$environment" --stack addons --action validate
./scripts/terraform/run.sh --environment "$environment" --stack addons --action plan --plan-file "$plan_file" --var-file "../../$generated_tfvars"
addons_apply_args=(--environment "$environment" --stack addons --action apply --plan-file "$plan_file")
if [[ "$confirm_production" == "true" ]]; then
  addons_apply_args+=(--confirm-production)
fi
./scripts/terraform/run.sh "${addons_apply_args[@]}"
