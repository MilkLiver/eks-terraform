#!/usr/bin/env bash
set -euo pipefail

what_if="false"
if [[ "${1:-}" == "--what-if" ]]; then
  what_if="true"
fi

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd -- "$script_dir/../.." && pwd)"

assert_repo_path() {
  local target="$1"
  local full_path

  full_path="$(realpath -m -- "$target")"
  case "$full_path" in
    "$repo_root" | "$repo_root"/*)
      ;;
    *)
      printf 'Refusing to remove path outside repository: %s\n' "$full_path" >&2
      exit 1
      ;;
  esac

  if [[ "$full_path" == "$repo_root" ]]; then
    printf 'Refusing to remove repository root: %s\n' "$full_path" >&2
    exit 1
  fi

  printf '%s\n' "$full_path"
}

remove_repo_item() {
  local path="$1"
  local full_path
  local display_path

  full_path="$(assert_repo_path "$repo_root/$path")"
  [[ -e "$full_path" ]] || return 0
  display_path="${full_path#"$repo_root/"}"

  if [[ "$what_if" == "true" ]]; then
    printf 'Would remove %s\n' "$display_path"
  else
    rm -rf -- "$full_path"
    printf 'Removed %s\n' "$display_path"
  fi
}

remove_repo_pattern() {
  local pattern="$1"
  local path
  local full_path
  local display_path

  shopt -s nullglob
  for path in "$repo_root"/$pattern; do
    [[ "$path" != *.tfvars.example ]] || continue
    full_path="$(assert_repo_path "$path")"
    display_path="${full_path#"$repo_root/"}"

    if [[ "$what_if" == "true" ]]; then
      printf 'Would remove %s\n' "$display_path"
    else
      rm -rf -- "$full_path"
      printf 'Removed %s\n' "$display_path"
    fi
  done
  shopt -u nullglob
}

literal_paths=(
  ".tmp"
  "reports"
  "stacks/core/.terraform"
  "stacks/addons/.terraform"
  "stacks/state-backend/.terraform"
  "tests/smoke/pod-identity-fixtures/terraform/.terraform"
  "tests/smoke/precreated-alb-targetgroup-binding/terraform/.terraform"
)

patterns=(
  "environments/*/*.tfvars"
  "stacks/*/tfplan"
  "stacks/*/terraform.tfstate"
  "stacks/*/terraform.tfstate.backup"
  "tests/smoke/*/tfvars/*.tfvars"
  "tests/smoke/*/terraform/tfplan"
  "tests/smoke/*/terraform/terraform.tfstate"
  "tests/smoke/*/terraform/terraform.tfstate.backup"
)

for path in "${literal_paths[@]}"; do
  remove_repo_item "$path"
done

for pattern in "${patterns[@]}"; do
  remove_repo_pattern "$pattern"
done

tracked_sensitive="$(git ls-files '*.tfvars' '*.tfstate' '*.tfplan' 'tfplan' || true)"
if [[ -n "$tracked_sensitive" ]]; then
  printf 'Tracked sensitive/generated-looking files detected:\n%s\n' "$tracked_sensitive" >&2
  exit 1
fi

echo "Pre-push local artifact cleanup completed."
