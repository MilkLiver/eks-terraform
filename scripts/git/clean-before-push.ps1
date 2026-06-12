[CmdletBinding(SupportsShouldProcess)]
param()

$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$repoRootWithSeparator = $repoRoot.TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar

function Assert-RepoPath {
  param([string]$Path)

  $fullPath = [IO.Path]::GetFullPath($Path)
  if ($fullPath -eq $repoRoot -or -not $fullPath.StartsWith($repoRootWithSeparator, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to remove path outside repository: $fullPath"
  }
  return $fullPath
}

function Remove-RepoItem {
  [CmdletBinding(SupportsShouldProcess)]
  param([string]$Path)

  $fullPath = Assert-RepoPath -Path (Join-Path $repoRoot $Path)
  if (-not (Test-Path -LiteralPath $fullPath)) {
    return
  }

  $displayPath = Resolve-Path -LiteralPath $fullPath -Relative
  if ($WhatIfPreference) {
    Write-Output "Would remove $displayPath"
  } elseif ($PSCmdlet.ShouldProcess($displayPath, "Remove local generated artifact")) {
    Remove-Item -LiteralPath $fullPath -Recurse -Force
    Write-Output "Removed $displayPath"
  }
}

function Remove-RepoPattern {
  [CmdletBinding(SupportsShouldProcess)]
  param([string]$Pattern)

  $searchPath = Join-Path $repoRoot $Pattern
  Get-ChildItem -Path $searchPath -Force -ErrorAction SilentlyContinue | ForEach-Object {
    if ($_.Name -like "*.tfvars.example") {
      return
    }

    $fullPath = Assert-RepoPath -Path $_.FullName
    $displayPath = Resolve-Path -LiteralPath $fullPath -Relative
    if ($WhatIfPreference) {
      Write-Output "Would remove $displayPath"
    } elseif ($PSCmdlet.ShouldProcess($displayPath, "Remove local generated artifact")) {
      Remove-Item -LiteralPath $fullPath -Recurse -Force
      Write-Output "Removed $displayPath"
    }
  }
}

$literalPaths = @(
  ".tmp",
  "reports",
  "stacks\core\.terraform",
  "stacks\addons\.terraform",
  "stacks\state-backend\.terraform",
  "tests\smoke\pod-identity-fixtures\terraform\.terraform",
  "tests\smoke\precreated-alb-targetgroup-binding\terraform\.terraform"
)

$patterns = @(
  "environments\*\*.tfvars",
  "stacks\*\tfplan",
  "stacks\*\terraform.tfstate",
  "stacks\*\terraform.tfstate.backup",
  "tests\smoke\*\tfvars\*.tfvars",
  "tests\smoke\*\terraform\tfplan",
  "tests\smoke\*\terraform\terraform.tfstate",
  "tests\smoke\*\terraform\terraform.tfstate.backup"
)

foreach ($path in $literalPaths) {
  Remove-RepoItem -Path $path
}

foreach ($pattern in $patterns) {
  Remove-RepoPattern -Pattern $pattern
}

$trackedSensitive = git ls-files "*.tfvars" "*.tfstate" "*.tfplan" "tfplan" 2>$null
if ($trackedSensitive) {
  Write-Warning "Tracked sensitive/generated-looking files detected:"
  $trackedSensitive | ForEach-Object { Write-Warning "  $_" }
  exit 1
}

Write-Output "Pre-push local artifact cleanup completed."
