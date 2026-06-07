param(
  [ValidateSet("dev")]
  [string]$Environment = "dev",

  [string]$Profile,
  [string]$Region = "ap-northeast-1",
  [string]$PlanFile = "tfplan",
  [int]$LocalPort = 9443,
  [switch]$SkipAddons
)

$ErrorActionPreference = "Stop"

if ($Profile) {
  $env:AWS_PROFILE = $Profile
}
$env:AWS_REGION = $Region

function Invoke-Step {
  param([scriptblock]$Script)
  & $Script
  if ($LASTEXITCODE -ne 0) {
    throw "Command failed with exit code $LASTEXITCODE"
  }
}

function Get-CoreOutput {
  $json = terraform -chdir=stacks/core output -json | ConvertFrom-Json
  if ($LASTEXITCODE -ne 0) {
    throw "Unable to read core outputs."
  }
  return $json
}

function Write-AddonsTfvars {
  param([object]$Outputs)

  $path = "environments/$Environment/addons.generated.tfvars"
  $endpoint = [uri]$Outputs.cluster_endpoint.value
$content = @"
aws_region  = "$Region"
project     = "$($Outputs.project.value)"
environment = "$Environment"

cluster_name              = "$($Outputs.cluster_name.value)"
vpc_id                    = "$($Outputs.vpc_id.value)"
cluster_oidc_provider_arn = "$($Outputs.cluster_oidc_provider_arn.value)"
cluster_oidc_provider_url = "$($Outputs.cluster_oidc_provider_url.value)"
efs_file_system_id        = "$($Outputs.efs_file_system_id.value)"

kubernetes_api_endpoint_override = "https://127.0.0.1:$LocalPort"
kubernetes_api_skip_tls_verify   = true
"@

  if ($Outputs.project_id.value) {
    $content = $content -replace "project     = `"$($Outputs.project.value)`"", "project     = `"$($Outputs.project.value)`"$([Environment]::NewLine)project_id  = `"$($Outputs.project_id.value)`""
  }

  if ($Outputs.cluster_admin_role_arn.value) {
    $content += [Environment]::NewLine
    $content += "kubernetes_auth_role_arn         = `"$($Outputs.cluster_admin_role_arn.value)`"$([Environment]::NewLine)"
  }

  Set-Content -Path $path -Value $content -Encoding ascii
  return "../../$path"
}

Invoke-Step { & .\scripts\terraform\run.ps1 -Environment $Environment -Stack core -Action init }
Invoke-Step { & .\scripts\terraform\run.ps1 -Environment $Environment -Stack core -Action validate }
Invoke-Step { & .\scripts\terraform\run.ps1 -Environment $Environment -Stack core -Action plan -PlanFile $PlanFile }
Invoke-Step { & .\scripts\terraform\run.ps1 -Environment $Environment -Stack core -Action apply -PlanFile $PlanFile }

if ($SkipAddons) {
  Write-Host "Core apply completed. Addons apply skipped."
  exit 0
}

$outputs = Get-CoreOutput
$addonsVarFile = Write-AddonsTfvars -Outputs $outputs
$endpointHost = ([uri]$outputs.cluster_endpoint.value).Host
$bastionId = $outputs.bastion_instance_id.value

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

$tunnel = Start-Process -FilePath "powershell" -ArgumentList $tunnelArgs -PassThru -WindowStyle Hidden

try {
  Start-Sleep -Seconds 10
  Invoke-Step { & .\scripts\terraform\run.ps1 -Environment $Environment -Stack addons -Action init }
  Invoke-Step { & .\scripts\terraform\run.ps1 -Environment $Environment -Stack addons -Action validate }
  Invoke-Step { & .\scripts\terraform\run.ps1 -Environment $Environment -Stack addons -Action plan -PlanFile $PlanFile -VarFile $addonsVarFile }
  Invoke-Step { & .\scripts\terraform\run.ps1 -Environment $Environment -Stack addons -Action apply -PlanFile $PlanFile }
}
finally {
  Stop-Process -Id $tunnel.Id -Force -ErrorAction SilentlyContinue
}
