param(
  [ValidateSet("dev")]
  [string]$Environment = "dev",

  [string]$Profile,
  [string]$Region = "ap-northeast-1",
  [string]$Kubeconfig
)

$ErrorActionPreference = "Continue"

if ($Profile) {
  $env:AWS_PROFILE = $Profile
}
$env:AWS_REGION = $Region
if ($Kubeconfig) {
  $env:KUBECONFIG = $Kubeconfig
}

function Invoke-SmokeCleanup {
  param([string]$Test)

  try {
    & .\scripts\smoke\run.ps1 -Environment $Environment -Test $Test -Action cleanup
  } catch {
    Write-Warning "Smoke cleanup failed for ${Test}: $($_.Exception.Message)"
  }
}

function Invoke-FixtureDestroy {
  param([string]$Path)

  if (Test-Path $Path -PathType Leaf) {
    try {
      & $Path -Environment $Environment -Profile $Profile -Region $Region
    } catch {
      Write-Warning "Fixture destroy failed for ${Path}: $($_.Exception.Message)"
    }
  }
}

Write-Host "Cleaning Kubernetes smoke resources..."
foreach ($test in @(
  "ingress",
  "shared-alb-ingress",
  "precreated-alb-targetgroup-binding",
  "storageclass",
  "parameter-store",
  "pod-identity-role"
)) {
  Invoke-SmokeCleanup -Test $test
}

Write-Host "Destroying smoke Terraform fixtures..."
Invoke-FixtureDestroy -Path ".\tests\smoke\precreated-alb-targetgroup-binding\scripts\destroy-windows.ps1"
Invoke-FixtureDestroy -Path ".\tests\smoke\pod-identity-fixtures\scripts\destroy-windows.ps1"

Write-Host "Cleaning retained smoke PVs and EFS access points when discoverable..."
try {
  $pvJson = kubectl get pv -o json | ConvertFrom-Json
  foreach ($pv in $pvJson.items) {
    $claim = $pv.spec.claimRef
    if ($claim -and $claim.namespace -eq "storageclass-smoke-test") {
      $handle = $pv.spec.csi.volumeHandle
      kubectl delete pv $pv.metadata.name --ignore-not-found=true | Out-Host
      if ($handle -match "fsap-[a-z0-9]+") {
        $accessPointId = $Matches[0]
        aws efs delete-access-point --region $Region --access-point-id $accessPointId 2>$null
      }
    }
  }
} catch {
  Write-Warning "Retained PV/access point cleanup skipped: $($_.Exception.Message)"
}

Write-Host "Smoke cleanup completed."
