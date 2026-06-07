param(
  [string]$ManifestPath = "$PSScriptRoot\..\manifests\shared-alb-ingress-smoke.yaml"
)

$ErrorActionPreference = "Stop"

function Get-IngressAddress {
  param(
    [string]$Name,
    [string]$Namespace
  )

  $address = kubectl get ingress $Name -n $Namespace -o jsonpath="{.status.loadBalancer.ingress[0].hostname}" 2>$null
  if ($LASTEXITCODE -ne 0) {
    return ""
  }
  return $address
}

function Wait-IngressAddress {
  param(
    [string]$Name,
    [string]$Namespace
  )

  for ($i = 0; $i -lt 90; $i++) {
    $address = Get-IngressAddress -Name $Name -Namespace $Namespace
    if ($address) {
      return $address
    }
    Start-Sleep -Seconds 10
  }

  throw "Timed out waiting for ingress address: $Namespace/$Name"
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

kubectl apply -f $ManifestPath
kubectl rollout status deployment/shared-alb-service-a -n shared-alb-ingress-smoke-a --timeout=180s
kubectl rollout status deployment/shared-alb-service-b -n shared-alb-ingress-smoke-b --timeout=180s

$addressA = Wait-IngressAddress -Name "shared-alb-service-a" -Namespace "shared-alb-ingress-smoke-a"
$addressB = Wait-IngressAddress -Name "shared-alb-service-b" -Namespace "shared-alb-ingress-smoke-b"

if ($addressA -ne $addressB) {
  Write-Error "Expected both ingresses to share one ALB, but got service-a-alb=$addressA and service-b-alb=$addressB"
}

kubectl get pods,service,ingress -n shared-alb-ingress-smoke-a -o wide
kubectl get pods,service,ingress -n shared-alb-ingress-smoke-b -o wide

Wait-NginxResponse -Url "http://$addressA/service-a"
Wait-NginxResponse -Url "http://$addressA/service-b"

Write-Host "shared-alb-dns=$addressA"
Write-Host "service-a-url=http://$addressA/service-a"
Write-Host "service-b-url=http://$addressA/service-b"
Write-Host "shared-alb-ingress-ok"
