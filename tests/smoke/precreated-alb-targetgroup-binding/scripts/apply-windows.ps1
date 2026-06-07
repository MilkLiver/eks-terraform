param(
  [ValidateSet("dev")]
  [string]$Environment = "dev",

  [string]$Profile,
  [string]$Region = "ap-northeast-1",
  [string]$PlanFile = "tfplan"
)

$ErrorActionPreference = "Stop"

if ($Profile) {
  $env:AWS_PROFILE = $Profile
}
$env:AWS_REGION = $Region

$fixtureRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\terraform")).Path
$varFile = (Resolve-Path (Join-Path $PSScriptRoot "..\tfvars\$Environment.tfvars")).Path
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..\..")).Path

function Invoke-Terraform {
  param([string[]]$Arguments)

  terraform @Arguments
  if ($LASTEXITCODE -ne 0) {
    throw "terraform $($Arguments -join ' ') failed with exit code $LASTEXITCODE"
  }
}

$tmpRoot = Join-Path $repoRoot ".tmp"
New-Item -ItemType Directory -Force -Path $tmpRoot | Out-Null
$env:TF_CLI_CONFIG_FILE = Join-Path $tmpRoot "terraformrc"
$env:TEMP = $tmpRoot
$env:TMP = $tmpRoot

Write-Host "Applying pre-created ALB smoke fixture from $fixtureRoot"
Invoke-Terraform @("-chdir=$fixtureRoot", "init")
Invoke-Terraform @("-chdir=$fixtureRoot", "validate")
Invoke-Terraform @("-chdir=$fixtureRoot", "plan", "-out=$PlanFile", "-var-file=$varFile")
Invoke-Terraform @("-chdir=$fixtureRoot", "apply", $PlanFile)
