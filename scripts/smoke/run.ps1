param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("dev")]
  [string]$Environment,

  [Parameter(Mandatory = $true)]
  [ValidateSet("ingress", "shared-alb-ingress", "precreated-alb-targetgroup-binding", "storageclass", "parameter-store", "pod-identity-role")]
  [string]$Test,

  [Parameter(Mandatory = $true)]
  [ValidateSet("run", "cleanup")]
  [string]$Action
)

$ErrorActionPreference = "Stop"

$scriptPath = Join-Path (Join-Path (Join-Path "tests" "smoke") $Test) (Join-Path "scripts" "$Action-windows.ps1")

if (-not (Test-Path $scriptPath -PathType Leaf)) {
  throw "Smoke script not found: $scriptPath"
}

Write-Host "Running $scriptPath"
& $scriptPath
