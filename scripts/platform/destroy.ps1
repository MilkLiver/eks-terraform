param(
  [ValidateSet("dev")]
  [string]$Environment = "dev",

  [string]$Profile,
  [string]$Region = "ap-northeast-1",
  [int]$LocalPort = 9443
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
$tunnel = Start-TunnelIfPossible -Outputs $outputs

try {
  if ($tunnel) {
    Start-Sleep -Seconds 10
  }

  Invoke-Step { & .\scripts\terraform\run.ps1 -Environment $Environment -Stack addons -Action destroy -AutoApprove }
}
finally {
  if ($tunnel) {
    Stop-Process -Id $tunnel.Id -Force -ErrorAction SilentlyContinue
  }
}

Invoke-Step { & .\scripts\terraform\run.ps1 -Environment $Environment -Stack core -Action destroy -AutoApprove }
