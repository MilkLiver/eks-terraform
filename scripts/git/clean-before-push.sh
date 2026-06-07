#!/usr/bin/env bash
set -euo pipefail

what_if="false"
if [[ "${1:-}" == "--what-if" ]]; then
  what_if="true"
fi

paths=(
  ".tmp"
  "reports"
  "environments/dev/addons.generated.tfvars"
  "environments/dev/core.tfvars"
  "stacks/core/tfplan"
  "stacks/addons/tfplan"
  "stacks/core/terraform.tfstate"
  "stacks/core/terraform.tfstate.backup"
  "stacks/addons/terraform.tfstate"
  "stacks/addons/terraform.tfstate.backup"
  "tests/smoke/pod-identity-fixtures/tfvars/dev.tfvars"
  "tests/smoke/precreated-alb-targetgroup-binding/tfvars/dev.tfvars"
  "tests/smoke/pod-identity-fixtures/terraform/tfplan"
  "tests/smoke/pod-identity-fixtures/terraform/terraform.tfstate"
  "tests/smoke/pod-identity-fixtures/terraform/terraform.tfstate.backup"
  "tests/smoke/precreated-alb-targetgroup-binding/terraform/tfplan"
  "tests/smoke/precreated-alb-targetgroup-binding/terraform/terraform.tfstate"
  "tests/smoke/precreated-alb-targetgroup-binding/terraform/terraform.tfstate.backup"
  "stacks/core/.terraform"
  "stacks/addons/.terraform"
  "tests/smoke/pod-identity-fixtures/terraform/.terraform"
  "tests/smoke/precreated-alb-targetgroup-binding/terraform/.terraform"
)

for path in "${paths[@]}"; do
  [[ -e "$path" ]] || continue
  if [[ "$what_if" == "true" ]]; then
    printf 'Would remove %s\n' "$path"
  else
    rm -rf -- "$path"
    printf 'Removed %s\n' "$path"
  fi
done

tracked_sensitive="$(git ls-files '*.tfvars' '*.tfstate' '*.tfplan' 'tfplan' || true)"
if [[ -n "$tracked_sensitive" ]]; then
  printf 'Tracked sensitive/generated-looking files detected:\n%s\n' "$tracked_sensitive" >&2
  exit 1
fi

echo "Pre-push local artifact cleanup completed."
