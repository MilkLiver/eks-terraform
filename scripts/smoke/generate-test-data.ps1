param(
  [ValidateSet("dev")]
  [string]$Environment = "dev",

  [Alias("Profile")]
  [string]$AwsProfile,
  [string]$Region = "ap-northeast-1",
  [int]$LocalPort = 9443
)

$ErrorActionPreference = "Stop"

if ($AwsProfile) {
  $env:AWS_PROFILE = $AwsProfile
}
$env:AWS_REGION = $Region

function Get-CoreOutput {
  $json = terraform -chdir=stacks/core output -json | ConvertFrom-Json
  if ($LASTEXITCODE -ne 0) {
    throw "Unable to read core Terraform outputs. Deploy core first."
  }
  return $json
}

$outputs = Get-CoreOutput
$podIdentityPath = "tests\smoke\pod-identity-fixtures\tfvars\$Environment.tfvars"
$precreatedAlbPath = "tests\smoke\precreated-alb-targetgroup-binding\tfvars\$Environment.tfvars"

New-Item -ItemType Directory -Force -Path (Split-Path $podIdentityPath) | Out-Null
New-Item -ItemType Directory -Force -Path (Split-Path $precreatedAlbPath) | Out-Null

@"
aws_region  = "$Region"
project     = "$($outputs.project.value)"
project_id  = "$($outputs.project_id.value)"
environment = "$($outputs.environment.value)"

cluster_name = "$($outputs.cluster_name.value)"

kubernetes_api_endpoint_override = "https://127.0.0.1:$LocalPort"
kubernetes_api_skip_tls_verify   = true
kubernetes_auth_role_arn         = "$($outputs.cluster_admin_role_arn.value)"

parameter_name  = "/$($outputs.project.value)/$Environment/smoke/parameter-store"
parameter_value = "parameter-store-smoke-value"
"@ | Set-Content -Path $podIdentityPath -Encoding ascii

$publicSubnets = $outputs.public_subnet_ids.value
$publicSubnetLines = ($publicSubnets | ForEach-Object { "  ""$_""," }) -join "`n"
@"
aws_region  = "$Region"
project     = "$($outputs.project.value)"
project_id  = "$($outputs.project_id.value)"
environment = "$($outputs.environment.value)"

vpc_id = "$($outputs.vpc_id.value)"
public_subnet_ids = [
$publicSubnetLines
]

allowed_source_cidrs = ["0.0.0.0/0"]
alb_target_cidrs     = ["$($outputs.vpc_cidr_block.value)"]
internal             = false

tags = {
  Owner      = "platform-team"
  CostCenter = "engineering"
}
"@ | Set-Content -Path $precreatedAlbPath -Encoding ascii

Write-Output "Generated ignored smoke test data:"
Write-Output "  $podIdentityPath"
Write-Output "  $precreatedAlbPath"
