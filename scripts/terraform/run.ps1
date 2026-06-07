param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("dev", "state-backend")]
  [string]$Environment,

  [Parameter(Mandatory = $true)]
  [ValidateSet("core", "addons", "state-backend")]
  [string]$Stack,

  [Parameter(Mandatory = $true)]
  [ValidateSet("init", "validate", "plan", "apply", "destroy", "output", "state-list")]
  [string]$Action,

  [string]$PlanFile = "tfplan",
  [string]$VarFile,
  [switch]$AutoApprove,
  [switch]$BackendFalse,
  [string[]]$ExtraArgs = @()
)

$ErrorActionPreference = "Stop"

function Initialize-HelmEnvironment {
  $helmRoot = Join-Path (Get-Location) ".tmp\helm"
  $helmCache = Join-Path $helmRoot "cache"
  $helmConfig = Join-Path $helmRoot "config"
  $helmData = Join-Path $helmRoot "data"
  $helmRepositoryCache = Join-Path $helmRoot "repository"
  $helmRepositoryConfig = Join-Path $helmRoot "repositories.yaml"

  foreach ($path in @($helmCache, $helmConfig, $helmData, $helmRepositoryCache)) {
    New-Item -ItemType Directory -Force -Path $path | Out-Null
  }

  $env:HELM_CACHE_HOME = $helmCache
  $env:HELM_CONFIG_HOME = $helmConfig
  $env:HELM_DATA_HOME = $helmData
  $env:HELM_REPOSITORY_CACHE = $helmRepositoryCache
  $env:HELM_REPOSITORY_CONFIG = $helmRepositoryConfig
}

Initialize-HelmEnvironment

function Resolve-StackPath {
  param(
    [string]$StackName
  )

  return Join-Path "stacks" $StackName
}

$stackPath = Resolve-StackPath -StackName $Stack

if (-not (Test-Path $stackPath -PathType Container)) {
  throw "Terraform stack path not found: $stackPath"
}

$defaultVarFile = Join-Path (Join-Path ".." (Join-Path ".." "environments")) (Join-Path $Environment "$Stack.tfvars")
$defaultExampleVarFile = "$defaultVarFile.example"
$effectiveVarFile = $VarFile
if (-not $effectiveVarFile) {
  if (Test-Path (Join-Path $stackPath $defaultVarFile)) {
    $effectiveVarFile = $defaultVarFile
  } elseif (Test-Path (Join-Path $stackPath $defaultExampleVarFile)) {
    $effectiveVarFile = $defaultExampleVarFile
  }
}

$terraformArgs = @("-chdir=$stackPath")

switch ($Action) {
  "init" {
    $terraformArgs += "init"
    if ($BackendFalse) {
      $terraformArgs += "-backend=false"
    }
  }
  "validate" {
    $terraformArgs += "validate"
  }
  "plan" {
    $terraformArgs += @("plan", "-out=$PlanFile")
    if ($effectiveVarFile) {
      $terraformArgs += "-var-file=$effectiveVarFile"
    }
  }
  "apply" {
    $terraformArgs += "apply"
    if ($AutoApprove) {
      $terraformArgs += "-auto-approve"
    }
    $terraformArgs += $PlanFile
  }
  "destroy" {
    $terraformArgs += "destroy"
    if ($AutoApprove) {
      $terraformArgs += "-auto-approve"
    }
    if ($effectiveVarFile) {
      $terraformArgs += "-var-file=$effectiveVarFile"
    }
  }
  "output" {
    $terraformArgs += @("output", "-json")
  }
  "state-list" {
    $terraformArgs += @("state", "list")
  }
}

$terraformArgs += $ExtraArgs

Write-Host "terraform $($terraformArgs -join ' ')"
terraform @terraformArgs
