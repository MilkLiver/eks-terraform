#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/terraform/run.sh --environment dev --stack core --action plan [options]

Options:
  --environment VALUE     dev, uat, or prod
  --stack VALUE           core, addons, or state-backend
  --action VALUE          init, validate, plan, apply, destroy, output, or state-list
  --plan-file VALUE       Terraform plan file name. Default: tfplan
  --var-file VALUE        Optional Terraform variable file path. Can be repeated.
  --auto-approve          Add -auto-approve for apply/destroy
  --confirm-production    Required for prod apply/destroy
  --backend-false         Add -backend=false for init
  --                      Pass remaining arguments to terraform
EOF
}

environment=""
stack=""
action=""
plan_file="tfplan"
var_files=()
auto_approve="false"
confirm_production="false"
backend_false="false"
extra_args=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --environment)
      environment="${2:-}"
      shift 2
      ;;
    --stack)
      stack="${2:-}"
      shift 2
      ;;
    --action)
      action="${2:-}"
      shift 2
      ;;
    --plan-file)
      plan_file="${2:-}"
      shift 2
      ;;
    --var-file)
      var_files+=("${2:-}")
      shift 2
      ;;
    --auto-approve)
      auto_approve="true"
      shift
      ;;
    --confirm-production)
      confirm_production="true"
      shift
      ;;
    --backend-false)
      backend_false="true"
      shift
      ;;
    --)
      shift
      extra_args+=("$@")
      break
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$environment" || -z "$stack" || -z "$action" ]]; then
  usage >&2
  exit 2
fi

case "$environment" in
  dev|uat|prod)
    ;;
  *)
    echo "Unknown environment: $environment" >&2
    usage >&2
    exit 2
    ;;
esac

if [[ "$environment" == "prod" && ( "$action" == "apply" || "$action" == "destroy" ) ]]; then
  if [[ "$confirm_production" != "true" ]]; then
    echo "Production $action requires --confirm-production." >&2
    exit 2
  fi
fi

for arg in "${extra_args[@]}"; do
  if [[ "$arg" == "-auto-approve" || "$arg" == -auto-approve=* ]]; then
    echo "Pass auto approval through --auto-approve so production safeguards can be enforced." >&2
    exit 2
  fi
done

helm_root="$PWD/.tmp/helm"
export HELM_CACHE_HOME="$helm_root/cache"
export HELM_CONFIG_HOME="$helm_root/config"
export HELM_DATA_HOME="$helm_root/data"
export HELM_REPOSITORY_CACHE="$helm_root/repository"
export HELM_REPOSITORY_CONFIG="$helm_root/repositories.yaml"
mkdir -p "$HELM_CACHE_HOME" "$HELM_CONFIG_HOME" "$HELM_DATA_HOME" "$HELM_REPOSITORY_CACHE"

stack_path="stacks/$stack"

if [[ ! -d "$stack_path" ]]; then
  echo "Terraform stack path not found: $stack_path" >&2
  exit 1
fi

tf_args=("-chdir=$stack_path")
effective_var_files=()
environment_root="../../environments/$environment"
default_common_var_file="$environment_root/common.tfvars"
default_common_example_var_file="$default_common_var_file.example"
default_stack_var_file="$environment_root/$stack.tfvars"
default_stack_example_var_file="$default_stack_var_file.example"

if [[ -f "$stack_path/$default_common_var_file" ]]; then
  effective_var_files+=("$default_common_var_file")
elif [[ -f "$stack_path/$default_common_example_var_file" ]]; then
  effective_var_files+=("$default_common_example_var_file")
fi

if [[ ${#var_files[@]} -gt 0 ]]; then
  effective_var_files+=("${var_files[@]}")
else
  if [[ -f "$stack_path/$default_stack_var_file" ]]; then
    effective_var_files+=("$default_stack_var_file")
  elif [[ -f "$stack_path/$default_stack_example_var_file" ]]; then
    effective_var_files+=("$default_stack_example_var_file")
  fi
fi

add_var_file_args() {
  local file
  for file in "${effective_var_files[@]}"; do
    tf_args+=("-var-file=$file")
  done
}

case "$action" in
  init)
    tf_args+=("init")
    [[ "$backend_false" == "true" ]] && tf_args+=("-backend=false")
    ;;
  validate)
    tf_args+=("validate")
    ;;
  plan)
    tf_args+=("plan" "-out=$plan_file")
    add_var_file_args
    ;;
  apply)
    tf_args+=("apply")
    [[ "$auto_approve" == "true" ]] && tf_args+=("-auto-approve")
    tf_args+=("$plan_file")
    ;;
  destroy)
    tf_args+=("destroy")
    [[ "$auto_approve" == "true" ]] && tf_args+=("-auto-approve")
    add_var_file_args
    ;;
  output)
    tf_args+=("output" "-json")
    ;;
  state-list)
    tf_args+=("state" "list")
    ;;
  *)
    echo "Unknown action: $action" >&2
    usage >&2
    exit 2
    ;;
esac

tf_args+=("${extra_args[@]}")

printf 'terraform'
printf ' %q' "${tf_args[@]}"
printf '\n'
terraform "${tf_args[@]}"
