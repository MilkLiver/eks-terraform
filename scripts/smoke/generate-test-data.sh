#!/usr/bin/env bash
set -euo pipefail

environment="dev"
profile=""
region="ap-northeast-1"
local_port="9443"

while [[ $# -gt 0 ]]; do
	case "$1" in
		--environment)
			environment="${2:-}"
			shift 2
			;;
		--profile)
			profile="${2:-}"
			shift 2
			;;
		--region)
			region="${2:-}"
			shift 2
			;;
		--local-port)
			local_port="${2:-}"
			shift 2
			;;
		-h | --help)
			echo "Usage: scripts/smoke/generate-test-data.sh [--environment dev] [--profile PROFILE] [--region REGION] [--local-port 9443]"
			exit 0
			;;
		*)
			echo "Unknown argument: $1" >&2
			exit 2
			;;
	esac
done

if [[ "$environment" != "dev" ]]; then
	echo "Only dev is currently supported." >&2
	exit 2
fi

[[ -n "$profile" ]] && export AWS_PROFILE="$profile"
export AWS_REGION="$region"

core_output() {
	terraform -chdir=stacks/core output -raw "$1"
}

project="$(core_output project)"
project_id="$(core_output project_id)"
cluster_name="$(core_output cluster_name)"
cluster_admin_role_arn="$(core_output cluster_admin_role_arn)"
vpc_id="$(core_output vpc_id)"
vpc_cidr_block="$(core_output vpc_cidr_block)"
mapfile -t public_subnet_ids < <(terraform -chdir=stacks/core output -json public_subnet_ids | sed -e 's/[][]//g' -e 's/[",]//g' | awk 'NF')

pod_identity_path="tests/smoke/pod-identity-fixtures/tfvars/${environment}.tfvars"
precreated_alb_path="tests/smoke/precreated-alb-targetgroup-binding/tfvars/${environment}.tfvars"
mkdir -p "$(dirname "$pod_identity_path")" "$(dirname "$precreated_alb_path")"

cat > "$pod_identity_path" <<EOF
aws_region  = "$region"
project     = "$project"
project_id  = "$project_id"
environment = "$environment"

cluster_name = "$cluster_name"

kubernetes_api_endpoint_override = "https://127.0.0.1:$local_port"
kubernetes_api_skip_tls_verify   = true
kubernetes_auth_role_arn         = "$cluster_admin_role_arn"

parameter_name  = "/$project/$environment/smoke/parameter-store"
parameter_value = "parameter-store-smoke-value"
EOF

cat > "$precreated_alb_path" <<EOF
aws_region  = "$region"
project     = "$project"
project_id  = "$project_id"
environment = "$environment"

vpc_id = "$vpc_id"
public_subnet_ids = [
$(printf '  "%s",\n' "${public_subnet_ids[@]}")
]

allowed_source_cidrs = ["0.0.0.0/0"]
alb_target_cidrs     = ["$vpc_cidr_block"]
internal             = false

tags = {
  Owner      = "platform-team"
  CostCenter = "engineering"
}
EOF

printf 'Generated ignored smoke test data:\n  %s\n  %s\n' "$pod_identity_path" "$precreated_alb_path"
