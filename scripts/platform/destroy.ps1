param(
  [ValidateSet("dev", "uat", "prod")]
  [string]$Environment = "dev",

  [string]$Profile,
  [string]$Region = "ap-northeast-1",
  [int]$LocalPort = 9443,
  [switch]$ConfirmProduction
)

$ErrorActionPreference = "Stop"

if ($Profile) {
  $env:AWS_PROFILE = $Profile
}
$env:AWS_REGION = $Region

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

function Write-AddonsTfvars {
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

kubernetes_api_endpoint_override = "https://127.0.0.1:$LocalPort"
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

function Start-TunnelIfPossible {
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
    "-LocalPort", "$LocalPort",
    "-Region", $Region,
    "-LogDirectory", $tunnelLogDir
  )
  if ($Profile) {
    $tunnelArgs += @("-Profile", $Profile)
  }

  return Start-Process -FilePath "powershell" -ArgumentList $tunnelArgs -PassThru -WindowStyle Hidden
}

$outputs = Get-CoreOutputOrNull
$addonsVarFile = Write-AddonsTfvars -Outputs $outputs
$tunnel = Start-TunnelIfPossible -Outputs $outputs

try {
  if ($tunnel) {
    Start-Sleep -Seconds 10
  }

  if ($addonsVarFile) {
    $addonsDestroyArgs = @("-Environment", $Environment, "-Stack", "addons", "-Action", "destroy", "-AutoApprove", "-VarFile", $addonsVarFile)
  } else {
    $addonsDestroyArgs = @("-Environment", $Environment, "-Stack", "addons", "-Action", "destroy", "-AutoApprove")
  }
  if ($ConfirmProduction) {
    $addonsDestroyArgs += "-ConfirmProduction"
  }
  Invoke-Step { & .\scripts\terraform\run.ps1 @addonsDestroyArgs }
}
finally {
  if ($tunnel) {
    Stop-Process -Id $tunnel.Id -Force -ErrorAction SilentlyContinue
  }
}

$coreDestroyArgs = @("-Environment", $Environment, "-Stack", "core", "-Action", "destroy", "-AutoApprove")
if ($ConfirmProduction) {
  $coreDestroyArgs += "-ConfirmProduction"
}
Invoke-Step { & .\scripts\terraform\run.ps1 @coreDestroyArgs }
