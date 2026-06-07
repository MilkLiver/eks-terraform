$ErrorActionPreference = "Stop"

$fixtureRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\terraform")).Path
$templatePath = (Resolve-Path (Join-Path $PSScriptRoot "..\manifests\precreated-alb-targetgroup-binding-smoke.yaml.tftpl")).Path
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..\..")).Path
$renderedPath = Join-Path $repoRoot ".tmp\precreated-alb-targetgroup-binding-smoke.yaml"

function Get-TerraformOutput {
  param([string]$Name)

  $value = terraform "-chdir=$fixtureRoot" output -raw $Name
  if ($LASTEXITCODE -ne 0) {
    throw "Unable to read Terraform output: $Name"
  }
  return $value
}

function Wait-NginxResponse {
  param([string]$Url)

  for ($i = 0; $i -lt 60; $i++) {
    try {
      $response = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 5
      if ($response.Content -match "Welcome to nginx") {
        return
      }
    }
    catch {
    }
    Start-Sleep -Seconds 10
  }

  throw "Timed out waiting for nginx response: $Url"
}

New-Item -ItemType Directory -Force -Path (Join-Path $repoRoot ".tmp") | Out-Null

$albDnsName = Get-TerraformOutput -Name "alb_dns_name"
$albSecurityGroupId = Get-TerraformOutput -Name "alb_security_group_id"
$serviceATargetGroupArn = Get-TerraformOutput -Name "service_a_target_group_arn"
$serviceBTargetGroupArn = Get-TerraformOutput -Name "service_b_target_group_arn"

$manifest = Get-Content -Raw -Path $templatePath
$manifest = $manifest.Replace("__ALB_SECURITY_GROUP_ID__", $albSecurityGroupId)
$manifest = $manifest.Replace("__SERVICE_A_TARGET_GROUP_ARN__", $serviceATargetGroupArn)
$manifest = $manifest.Replace("__SERVICE_B_TARGET_GROUP_ARN__", $serviceBTargetGroupArn)
Set-Content -Path $renderedPath -Value $manifest -Encoding ascii

kubectl apply -f $renderedPath
kubectl rollout status deployment/precreated-alb-service-a -n precreated-alb-smoke-a --timeout=180s
kubectl rollout status deployment/precreated-alb-service-b -n precreated-alb-smoke-b --timeout=180s

kubectl get pods,service,targetgroupbinding -n precreated-alb-smoke-a -o wide
kubectl get pods,service,targetgroupbinding -n precreated-alb-smoke-b -o wide

Wait-NginxResponse -Url "http://$albDnsName/service-a"
Wait-NginxResponse -Url "http://$albDnsName/service-b"

Write-Host "precreated-alb-dns=$albDnsName"
Write-Host "service-a-url=http://$albDnsName/service-a"
Write-Host "service-b-url=http://$albDnsName/service-b"
Write-Host "precreated-alb-targetgroup-binding-ok"
