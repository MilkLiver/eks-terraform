#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/terraform/run.sh --environment dev --stack core --action plan [options]

Options:
  --environment VALUE     dev or state-backend
  --stack VALUE           core, addons, or state-backend
  --action VALUE          init, validate, plan, apply, destroy, output, or state-list
  --plan-file VALUE       Terraform plan file name. Default: tfplan
  --var-file VALUE        Optional Terraform variable file path, relative to stack dir if desired
  --auto-approve          Add -auto-approve for apply/destroy
  --backend-false         Add -backend=false for init
  --                      Pass remaining arguments to terraform
EOF
}

environment=""
stack=""
action=""
plan_file="tfplan"
var_file=""
auto_approve="false"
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
      var_file="${2:-}"
      shift 2
      ;;
    --auto-approve)
      auto_approve="true"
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
effective_var_file="$var_file"
default_var_file="../../environments/$environment/$stack.tfvars"
default_example_var_file="$default_var_file.example"

if [[ -z "$effective_var_file" ]]; then
  if [[ -f "$stack_path/$default_var_file" ]]; then
    effective_var_file="$default_var_file"
  elif [[ -f "$stack_path/$default_example_var_file" ]]; then
    effective_var_file="$default_example_var_file"
  fi
fi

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
    [[ -n "$effective_var_file" ]] && tf_args+=("-var-file=$effective_var_file")
    ;;
  apply)
    tf_args+=("apply")
    [[ "$auto_approve" == "true" ]] && tf_args+=("-auto-approve")
    tf_args+=("$plan_file")
    ;;
  destroy)
    tf_args+=("destroy")
    [[ "$auto_approve" == "true" ]] && tf_args+=("-auto-approve")
    [[ -n "$effective_var_file" ]] && tf_args+=("-var-file=$effective_var_file")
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
