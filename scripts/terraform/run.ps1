param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("dev", "uat", "prod")]
  [string]$Environment,

  [Parameter(Mandatory = $true)]
  [ValidateSet("core", "addons", "state-backend")]
  [string]$Stack,

  [Parameter(Mandatory = $true)]
  [ValidateSet("init", "validate", "plan", "apply", "destroy", "output", "state-list")]
  [string]$Action,

  [string]$PlanFile = "tfplan",
  [string[]]$VarFile = @(),
  [switch]$AutoApprove,
  [switch]$ConfirmProduction,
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

if ($Environment -eq "prod" -and $Action -in @("apply", "destroy")) {
  if (-not $ConfirmProduction) {
    throw "Production $Action requires -ConfirmProduction."
  }
}

if ($ExtraArgs | Where-Object { $_ -eq "-auto-approve" -or $_ -like "-auto-approve=*" }) {
  throw "Pass auto approval through -AutoApprove so production safeguards can be enforced."
}

$environmentRoot = Join-Path (Join-Path ".." (Join-Path ".." "environments")) $Environment
$defaultCommonVarFile = Join-Path $environmentRoot "common.tfvars"
$defaultCommonExampleVarFile = "$defaultCommonVarFile.example"
$defaultStackVarFile = Join-Path $environmentRoot "$Stack.tfvars"
$defaultStackExampleVarFile = "$defaultStackVarFile.example"

$effectiveVarFiles = @()

if (Test-Path (Join-Path $stackPath $defaultCommonVarFile)) {
  $effectiveVarFiles += $defaultCommonVarFile
} elseif (Test-Path (Join-Path $stackPath $defaultCommonExampleVarFile)) {
  $effectiveVarFiles += $defaultCommonExampleVarFile
}

if ($VarFile.Count -gt 0) {
  $effectiveVarFiles += $VarFile
} else {
  if (Test-Path (Join-Path $stackPath $defaultStackVarFile)) {
    $effectiveVarFiles += $defaultStackVarFile
  } elseif (Test-Path (Join-Path $stackPath $defaultStackExampleVarFile)) {
    $effectiveVarFiles += $defaultStackExampleVarFile
  }
}

function Add-VarFileArgument {
  foreach ($file in $effectiveVarFiles) {
    $script:terraformArgs += "-var-file=$file"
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
    Add-VarFileArgument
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
    Add-VarFileArgument
  }
  "output" {
    $terraformArgs += @("output", "-json")
  }
  "state-list" {
    $terraformArgs += @("state", "list")
  }
}

$terraformArgs += $ExtraArgs

Write-Output "terraform $($terraformArgs -join ' ')"
terraform @terraformArgs
