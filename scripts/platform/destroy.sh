#!/usr/bin/env bash
set -euo pipefail

environment="dev"
profile=""
region="ap-northeast-1"
local_port="9443"
confirm_production="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --environment) environment="${2:-}"; shift 2 ;;
    --profile) profile="${2:-}"; shift 2 ;;
    --region) region="${2:-}"; shift 2 ;;
    --local-port) local_port="${2:-}"; shift 2 ;;
    --confirm-production) confirm_production="true"; shift ;;
    -h|--help)
      echo "Usage: scripts/platform/destroy.sh [--environment dev|uat|prod] [--profile PROFILE] [--region REGION] [--confirm-production]"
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
  echo "Production destroy requires --confirm-production." >&2
  exit 2
fi

optional_core_output() {
  terraform -chdir=stacks/core output -raw "$1" 2>/dev/null || true
}

write_addons_tfvars() {
  local cluster_name project project_id vpc_id oidc_arn oidc_url efs_id admin_role generated_tfvars temp_tfvars

  cluster_name="$(optional_core_output cluster_name)"
  project="$(optional_core_output project)"
  project_id="$(optional_core_output project_id)"
  vpc_id="$(optional_core_output vpc_id)"
  oidc_arn="$(optional_core_output cluster_oidc_provider_arn)"
  oidc_url="$(optional_core_output cluster_oidc_provider_url)"
  efs_id="$(optional_core_output efs_file_system_id)"
  admin_role="$(optional_core_output cluster_admin_role_arn)"

  if [[ -z "$cluster_name" || -z "$project" || -z "$vpc_id" || -z "$oidc_arn" || -z "$oidc_url" || -z "$efs_id" ]]; then
    return 1
  fi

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

  if [[ -n "$admin_role" && "$admin_role" != "None" && "$admin_role" != "null" ]]; then
    printf 'kubernetes_auth_role_arn         = "%s"\n' "$admin_role" >> "$generated_tfvars"
  fi

  printf '../../%s\n' "$generated_tfvars"
}

host_from_url() {
  local url="$1"
  local without_scheme="${url#*://}"
  printf '%s\n' "${without_scheme%%/*}"
}

tunnel_pid=""
addons_var_file=""
if terraform -chdir=stacks/core output cluster_endpoint >/dev/null 2>&1; then
  endpoint="$(optional_core_output cluster_endpoint)"
  bastion_id="$(optional_core_output bastion_instance_id)"
  if [[ -n "$endpoint" && -n "$bastion_id" ]]; then
    addons_var_file="$(write_addons_tfvars || true)"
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

if [[ -n "$addons_var_file" ]]; then
  addons_destroy_args=(--environment "$environment" --stack addons --action destroy --auto-approve --var-file "$addons_var_file")
else
  addons_destroy_args=(--environment "$environment" --stack addons --action destroy --auto-approve)
fi
if [[ "$confirm_production" == "true" ]]; then
  addons_destroy_args+=(--confirm-production)
fi
./scripts/terraform/run.sh "${addons_destroy_args[@]}"

if [[ -n "$tunnel_pid" ]]; then
  kill "$tunnel_pid" 2>/dev/null || true
  tunnel_pid=""
fi

core_destroy_args=(--environment "$environment" --stack core --action destroy --auto-approve)
if [[ "$confirm_production" == "true" ]]; then
  core_destroy_args+=(--confirm-production)
fi
./scripts/terraform/run.sh "${core_destroy_args[@]}"
