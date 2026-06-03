#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/smoke/run.sh --environment dev --test ingress --action run

Options:
  --environment VALUE   dev
  --test VALUE          ingress, shared-alb-ingress, precreated-alb-targetgroup-binding, storageclass, parameter-store, or pod-identity-role
  --action VALUE        run or cleanup
EOF
}

environment=""
test_name=""
action=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --environment)
      environment="${2:-}"
      shift 2
      ;;
    --test)
      test_name="${2:-}"
      shift 2
      ;;
    --action)
      action="${2:-}"
      shift 2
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

case "$test_name" in
  ingress|shared-alb-ingress|precreated-alb-targetgroup-binding|storageclass|parameter-store|pod-identity-role) ;;
  *)
    usage >&2
    exit 2
    ;;
esac

case "$action" in
  run|cleanup) ;;
  *)
    usage >&2
    exit 2
    ;;
esac

if [[ "$environment" != "dev" ]]; then
  usage >&2
  exit 2
fi

script_path="tests/smoke/$test_name/scripts/$action-linux.sh"

if [[ ! -f "$script_path" ]]; then
  echo "Smoke script not found: $script_path" >&2
  exit 1
fi

echo "Running $script_path"
exec "$script_path"
