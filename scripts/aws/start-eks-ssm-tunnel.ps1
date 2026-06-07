param(
  [Parameter(Mandatory = $true)]
  [string]$BastionInstanceId,

  [Parameter(Mandatory = $true)]
  [string]$EksEndpointHost,

  [int]$LocalPort = 9443,
  [int]$RemotePort = 443,
  [string]$Region = "ap-northeast-1",
  [string]$Profile,
  [string]$LogDirectory = ".tmp"
)

$ErrorActionPreference = "Stop"

New-Item -ItemType Directory -Force $LogDirectory | Out-Null

$parameters = @{
  host       = @($EksEndpointHost)
  portNumber = @("$RemotePort")
  localPortNumber = @("$LocalPort")
} | ConvertTo-Json -Compress

$parameterFile = Join-Path $LogDirectory "ssm-port-forward-parameters.json"
$parameters | Set-Content -Path $parameterFile -Encoding ascii

$awsArgs = @(
  "ssm", "start-session",
  "--region", $Region,
  "--target", $BastionInstanceId,
  "--document-name", "AWS-StartPortForwardingSessionToRemoteHost",
  "--parameters", "file://$parameterFile"
)

if ($Profile) {
  $awsArgs += @("--profile", $Profile)
}

Write-Host "Starting SSM tunnel: 127.0.0.1:$LocalPort -> $EksEndpointHost`:$RemotePort via $BastionInstanceId"
Write-Host "aws $($awsArgs -join ' ')"
aws @awsArgs
