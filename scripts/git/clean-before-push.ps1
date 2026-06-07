param(
  [switch]$WhatIf
)

$ErrorActionPreference = "Stop"

$paths = @(
  ".tmp",
  "reports",
  "environments\dev\addons.generated.tfvars",
  "environments\dev\core.tfvars",
  "stacks\core\tfplan",
  "stacks\addons\tfplan",
  "stacks\core\terraform.tfstate",
  "stacks\core\terraform.tfstate.backup",
  "stacks\addons\terraform.tfstate",
  "stacks\addons\terraform.tfstate.backup",
  "tests\smoke\pod-identity-fixtures\tfvars\dev.tfvars",
  "tests\smoke\precreated-alb-targetgroup-binding\tfvars\dev.tfvars",
  "tests\smoke\pod-identity-fixtures\terraform\tfplan",
  "tests\smoke\pod-identity-fixtures\terraform\terraform.tfstate",
  "tests\smoke\pod-identity-fixtures\terraform\terraform.tfstate.backup",
  "tests\smoke\precreated-alb-targetgroup-binding\terraform\tfplan",
  "tests\smoke\precreated-alb-targetgroup-binding\terraform\terraform.tfstate",
  "tests\smoke\precreated-alb-targetgroup-binding\terraform\terraform.tfstate.backup"
)

$dirs = @(
  "stacks\core\.terraform",
  "stacks\addons\.terraform",
  "tests\smoke\pod-identity-fixtures\terraform\.terraform",
  "tests\smoke\precreated-alb-targetgroup-binding\terraform\.terraform"
)

foreach ($path in $paths + $dirs) {
  if (Test-Path $path) {
    if ($WhatIf) {
      Write-Host "Would remove $path"
    } else {
      Remove-Item -LiteralPath $path -Recurse -Force
      Write-Host "Removed $path"
    }
  }
}

$trackedSensitive = git ls-files "*.tfvars" "*.tfstate" "*.tfplan" "tfplan" 2>$null
if ($trackedSensitive) {
  Write-Warning "Tracked sensitive/generated-looking files detected:"
  $trackedSensitive | ForEach-Object { Write-Warning "  $_" }
  exit 1
}

Write-Host "Pre-push local artifact cleanup completed."
