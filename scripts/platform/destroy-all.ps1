param(
  [ValidateSet("dev")]
  [string]$Environment = "dev",

  [string]$Profile,
  [string]$Region = "ap-northeast-1",
  [int]$LocalPort = 9443,
  [switch]$SkipSmokeCleanup
)

$ErrorActionPreference = "Stop"

if ($Profile) {
  $env:AWS_PROFILE = $Profile
}
$env:AWS_REGION = $Region

if (-not $SkipSmokeCleanup) {
  $kubeconfig = ".tmp\$Environment-destroy-smoke.kubeconfig"
  $tunnel = $null
  try {
    $outputs = terraform -chdir=stacks/core output -json 2>$null | ConvertFrom-Json
    if ($LASTEXITCODE -eq 0 -and $outputs.bastion_instance_id -and $outputs.cluster_endpoint) {
      $endpointHost = ([uri]$outputs.cluster_endpoint.value).Host
      $bastionId = $outputs.bastion_instance_id.value
      $clusterName = $outputs.cluster_name.value
      $roleArn = $outputs.cluster_admin_role_arn.value
      $logDir = ".tmp\destroy-$Environment"
      New-Item -ItemType Directory -Force -Path $logDir | Out-Null
      $args = @(
        "-NoProfile", "-ExecutionPolicy", "Bypass",
        "-File", "scripts/aws/start-eks-ssm-tunnel.ps1",
        "-BastionInstanceId", $bastionId,
        "-EksEndpointHost", $endpointHost,
        "-LocalPort", "$LocalPort",
        "-Region", $Region,
        "-LogDirectory", $logDir
      )
      if ($Profile) {
        $args += @("-Profile", $Profile)
      }
      $tunnel = Start-Process -FilePath "powershell" -ArgumentList $args -PassThru -WindowStyle Hidden
      Start-Sleep -Seconds 12
      @"
apiVersion: v1
kind: Config
clusters:
- name: $clusterName
  cluster:
    server: https://127.0.0.1:$LocalPort
    insecure-skip-tls-verify: true
contexts:
- name: $clusterName
  context:
    cluster: $clusterName
    user: $clusterName
current-context: $clusterName
users:
- name: $clusterName
  user:
    exec:
      apiVersion: client.authentication.k8s.io/v1beta1
      command: aws
      args:
      - eks
      - get-token
      - --cluster-name
      - $clusterName
      - --region
      - $Region
      - --role-arn
      - $roleArn
"@ | Set-Content -Path $kubeconfig -Encoding ascii
    }
  } catch {
    Write-Warning "Unable to create smoke cleanup tunnel; continuing with platform destroy. $($_.Exception.Message)"
  }

  try {
    & .\scripts\smoke\cleanup-all.ps1 -Environment $Environment -Profile $Profile -Region $Region -Kubeconfig $kubeconfig
  } finally {
    if ($tunnel) {
      Stop-Process -Id $tunnel.Id -Force -ErrorAction SilentlyContinue
    }
  }
}

& .\scripts\platform\destroy.ps1 -Environment $Environment -Profile $Profile -Region $Region -LocalPort $LocalPort
