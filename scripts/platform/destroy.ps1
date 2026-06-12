param(
  [ValidateSet("dev", "uat", "prod")]
  [string]$Environment = "dev",

  [Alias("Profile")]
  [string]$AwsProfile,
  [string]$Region = "ap-northeast-1",
  [int]$LocalPort = 9443,
  [switch]$ConfirmProduction
)

$ErrorActionPreference = "Stop"

if ($AwsProfile) {
  $env:AWS_PROFILE = $AwsProfile
}
$env:AWS_REGION = $Region
$localTunnelPort = $LocalPort

if ($Environment -eq "prod" -and -not $ConfirmProduction) {
  throw "Production destroy requires -ConfirmProduction."
}

function Invoke-Step {
  param([scriptblock]$Script)
  & $Script
  if ($LASTEXITCODE -ne 0) {
    throw "Command failed with exit code $LASTEXITCODE"
  }
}

function Get-CoreOutputOrNull {
  try {
    $json = terraform -chdir=stacks/core output -json 2>$null | ConvertFrom-Json
    if ($LASTEXITCODE -eq 0) {
      return $json
    }
  } catch {
    return $null
  }
  return $null
}

function Write-AddonInputFile {
  param([object]$Outputs)

  if (-not $Outputs -or -not $Outputs.cluster_endpoint) {
    return $null
  }

  $path = "environments/$Environment/addons.generated.tfvars"
$content = @"
cluster_name              = "$($Outputs.cluster_name.value)"
vpc_id                    = "$($Outputs.vpc_id.value)"
cluster_oidc_provider_arn = "$($Outputs.cluster_oidc_provider_arn.value)"
cluster_oidc_provider_url = "$($Outputs.cluster_oidc_provider_url.value)"
efs_file_system_id        = "$($Outputs.efs_file_system_id.value)"

kubernetes_api_endpoint_override = "https://127.0.0.1:$localTunnelPort"
kubernetes_api_skip_tls_verify   = true
"@

  if ($Outputs.project_id -and $Outputs.project_id.value) {
    $content = "project_id  = `"$($Outputs.project_id.value)`"$([Environment]::NewLine)" + $content
  }

  if ($Outputs.cluster_admin_role_arn -and $Outputs.cluster_admin_role_arn.value) {
    $content += [Environment]::NewLine
    $content += "kubernetes_auth_role_arn         = `"$($Outputs.cluster_admin_role_arn.value)`"$([Environment]::NewLine)"
  }

  Set-Content -Path $path -Value $content -Encoding ascii
  return "../../$path"
}

function Get-TunnelProcessIfPossible {
  param([object]$Outputs)

  if (-not $Outputs -or -not $Outputs.bastion_instance_id -or -not $Outputs.cluster_endpoint) {
    return $null
  }

  $endpointHost = ([uri]$Outputs.cluster_endpoint.value).Host
  $bastionId = $Outputs.bastion_instance_id.value
  $tunnelLogDir = ".tmp/platform-$Environment"
  New-Item -ItemType Directory -Force $tunnelLogDir | Out-Null

  $tunnelArgs = @(
    "-NoProfile",
    "-ExecutionPolicy", "Bypass",
    "-File", "scripts/aws/start-eks-ssm-tunnel.ps1",
    "-BastionInstanceId", $bastionId,
    "-EksEndpointHost", $endpointHost,
    "-LocalPort", "$localTunnelPort",
    "-Region", $Region,
    "-LogDirectory", $tunnelLogDir
  )
  if ($AwsProfile) {
    $tunnelArgs += @("-Profile", $AwsProfile)
  }

  return Start-Process -FilePath "powershell" -ArgumentList $tunnelArgs -PassThru -WindowStyle Hidden
}

$outputs = Get-CoreOutputOrNull
$addonsVarFile = Write-AddonInputFile -Outputs $outputs
$tunnel = Get-TunnelProcessIfPossible -Outputs $outputs

try {
  if ($tunnel) {
    Start-Sleep -Seconds 10
  }

  if ($addonsVarFile) {
    $addonsDestroyArgs = @{
      Environment = $Environment
      Stack       = "addons"
      Action      = "destroy"
      AutoApprove = $true
      VarFile     = @($addonsVarFile)
    }
  } else {
    $addonsDestroyArgs = @{
      Environment = $Environment
      Stack       = "addons"
      Action      = "destroy"
      AutoApprove = $true
    }
  }
  if ($ConfirmProduction) {
    $addonsDestroyArgs.ConfirmProduction = $true
  }
  Invoke-Step { & .\scripts\terraform\run.ps1 @addonsDestroyArgs }
}
finally {
  if ($tunnel) {
    Stop-Process -Id $tunnel.Id -Force -ErrorAction SilentlyContinue
  }
}

$coreDestroyArgs = @{
  Environment = $Environment
  Stack       = "core"
  Action      = "destroy"
  AutoApprove = $true
}
if ($ConfirmProduction) {
  $coreDestroyArgs.ConfirmProduction = $true
}
Invoke-Step { & .\scripts\terraform\run.ps1 @coreDestroyArgs }
