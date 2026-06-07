# Smoke Tests

These manifests and scripts are intentionally kept in the repository as reusable
validation assets. Prefer the shared runner in `scripts/smoke` so test command
flow stays separate from environment-specific assets.

## Layout

Smoke tests are grouped by capability. Each capability keeps Kubernetes
manifests and executable helpers in separate folders:

```text
tests/smoke/
  ingress/
    manifests/
      nginx-ingress-smoke.yaml
    scripts/
      run-linux.sh
      cleanup-linux.sh
      run-windows.ps1
      cleanup-windows.ps1
  shared-alb-ingress/
    manifests/
      shared-alb-ingress-smoke.yaml
    scripts/
      run-linux.sh
      cleanup-linux.sh
      run-windows.ps1
      cleanup-windows.ps1
  precreated-alb-targetgroup-binding/
    terraform/
      main.tf
    tfvars/
      dev.tfvars.example
    manifests/
      precreated-alb-targetgroup-binding-smoke.yaml.tftpl
    scripts/
      apply-linux.sh
      destroy-linux.sh
      run-linux.sh
      cleanup-linux.sh
      apply-windows.ps1
      destroy-windows.ps1
      run-windows.ps1
      cleanup-windows.ps1
  storageclass/
    manifests/
      storageclass-pv-smoke.yaml
    scripts/
      run-linux.sh
      cleanup-linux.sh
      run-windows.ps1
      cleanup-windows.ps1
  parameter-store/
    manifests/
      parameter-store-pod-identity-smoke.yaml
    scripts/
      run-linux.sh
      cleanup-linux.sh
      run-windows.ps1
      cleanup-windows.ps1
  pod-identity-role/
    manifests/
      pod-identity-role-smoke.yaml
    scripts/
      run-linux.sh
      cleanup-linux.sh
      run-windows.ps1
      cleanup-windows.ps1
  pod-identity-fixtures/
    terraform/
      main.tf
    tfvars/
      dev.tfvars.example
    scripts/
      apply-windows.ps1
      destroy-windows.ps1
      apply-linux.sh
      destroy-linux.sh
```

## Prerequisites

- The `core` stack has created the private EKS cluster.
- The `addons` stack has installed AWS Load Balancer Controller and the StorageClasses.
- `kubectl` can reach the private EKS API endpoint from a VPC runner, SSM tunnel, VPN, Direct Connect, or another connected network.
- Copy `tests/smoke/pod-identity-fixtures/tfvars/dev.tfvars.example` to
  `tests/smoke/pod-identity-fixtures/tfvars/dev.tfvars` and set the real
  `kubernetes_auth_role_arn` before applying Pod Identity smoke fixtures.

## Nginx Ingress

Linux:

```bash
./scripts/smoke/run.sh --environment dev --test ingress --action run
./scripts/smoke/run.sh --environment dev --test ingress --action cleanup
```

Windows PowerShell:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test ingress -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test ingress -Action cleanup
```

The ingress creates an internet-facing ALB for HTTP testing. Delete it after validation.

## Shared ALB Ingress

This validates that two extra nginx services can share one ALB through AWS Load
Balancer Controller IngressGroup annotations. The original single-service
`ingress` smoke test remains separate and unchanged.

Linux:

```bash
./scripts/smoke/run.sh --environment dev --test shared-alb-ingress --action run
./scripts/smoke/run.sh --environment dev --test shared-alb-ingress --action cleanup
```

Windows PowerShell:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test shared-alb-ingress -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test shared-alb-ingress -Action cleanup
```

Expected output:

```text
shared-alb-dns=<alb-dns-name>
service-a-url=http://<alb-dns-name>/service-a
service-b-url=http://<alb-dns-name>/service-b
shared-alb-ingress-ok
```

The test creates two namespaces and two Ingress resources with the same
`alb.ingress.kubernetes.io/group.name`. It confirms both Ingress resources
receive the same ALB DNS name, then confirms `/service-a` and `/service-b`
both return the nginx default page.

The public paths are rewritten at the ALB listener rule level to each backend
service's `/` path by using
`alb.ingress.kubernetes.io/transforms.<serviceName>`. This requires an AWS Load
Balancer Controller version that supports URL rewrite transforms. Delete it
after validation.

## Pre-created ALB with TargetGroupBinding

This validates the supported existing-ALB pattern. A Terraform fixture creates
one ALB, two target groups, and listener rules for `/service-a` and
`/service-b`. Kubernetes then uses two `TargetGroupBinding` objects to attach
two nginx `ClusterIP` services to those pre-created target groups.

The ALB listener rules rewrite `/service-a` and `/service-b` to each target
service's `/` path before forwarding. The fixture uses AWS provider 6.x because
ALB listener rule URL rewrite transforms are a newer ELBv2 feature.

This is intentionally not an Ingress test. AWS Load Balancer Controller Ingress
is designed to create and manage ALBs for Ingress resources. For ALBs created
outside Kubernetes, use `TargetGroupBinding`.

Linux:

```bash
cp tests/smoke/precreated-alb-targetgroup-binding/tfvars/dev.tfvars.example \
  tests/smoke/precreated-alb-targetgroup-binding/tfvars/dev.tfvars

./tests/smoke/precreated-alb-targetgroup-binding/scripts/apply-linux.sh \
  --environment dev --profile <aws-profile>

./scripts/smoke/run.sh \
  --environment dev --test precreated-alb-targetgroup-binding --action run

./scripts/smoke/run.sh \
  --environment dev --test precreated-alb-targetgroup-binding --action cleanup

./tests/smoke/precreated-alb-targetgroup-binding/scripts/destroy-linux.sh \
  --environment dev --profile <aws-profile>
```

Windows PowerShell:

```powershell
Copy-Item `
  tests\smoke\precreated-alb-targetgroup-binding\tfvars\dev.tfvars.example `
  tests\smoke\precreated-alb-targetgroup-binding\tfvars\dev.tfvars

.\tests\smoke\precreated-alb-targetgroup-binding\scripts\apply-windows.ps1 `
  -Environment dev -Profile <aws-profile>

.\scripts\smoke\run.ps1 `
  -Environment dev -Test precreated-alb-targetgroup-binding -Action run

.\scripts\smoke\run.ps1 `
  -Environment dev -Test precreated-alb-targetgroup-binding -Action cleanup

.\tests\smoke\precreated-alb-targetgroup-binding\scripts\destroy-windows.ps1 `
  -Environment dev -Profile <aws-profile>
```

Expected output:

```text
precreated-alb-dns=<alb-dns-name>
service-a-url=http://<alb-dns-name>/service-a
service-b-url=http://<alb-dns-name>/service-b
precreated-alb-targetgroup-binding-ok
```

## StorageClass

Linux:

```bash
./scripts/smoke/run.sh --environment dev --test storageclass --action run
./scripts/smoke/run.sh --environment dev --test storageclass --action cleanup
```

Windows PowerShell:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test storageclass -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test storageclass -Action cleanup
```

Expected log output:

```text
gp3-ok
efs-ok
```

Because `efs-sc` uses `Retain`, dynamic EFS PVs can remain after namespace deletion. For disposable smoke tests, delete the released PV and matching EFS access point if one remains.

## Parameter Store with EKS Pod Identity

This validates that one Kubernetes service account can read its own Parameter
Store path through EKS Pod Identity.

Prerequisites:

- The core stack installed the `eks-pod-identity-agent` EKS add-on.
- Apply the test-only fixture Terraform in
  `tests/smoke/pod-identity-fixtures`. It creates the temporary SSM parameter,
  smoke IAM role, service account, and EKS Pod Identity association for
  `parameter-store-smoke-test/parameter-reader`. The example in
  `examples/workload-iam/pod-identity-parameter-store` shows the IAM role, policy, Kubernetes
  service account, and `aws_eks_pod_identity_association` resources.
- If the parameter is a `SecureString` encrypted by a customer managed KMS key,
  include `kms:Decrypt` for that key in the service role.

Linux:

```bash
./scripts/smoke/run.sh --environment dev --test parameter-store --action run
./scripts/smoke/run.sh --environment dev --test parameter-store --action cleanup
```

Windows PowerShell:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test parameter-store -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test parameter-store -Action cleanup
```

Expected log output:

```text
parameter-store-value=parameter-store-smoke-value
parameter-store-ok
```

## Generic AWS Role with EKS Pod Identity

This validates that one Kubernetes service account can assume its associated
workload IAM role and call AWS APIs. Use it for non-Parameter Store permissions
such as S3, SQS, DynamoDB, SNS, Secrets Manager, or cross-account role access.

Prerequisites:

- The core stack installed the `eks-pod-identity-agent` EKS add-on.
- Apply the test-only fixture Terraform in
  `tests/smoke/pod-identity-fixtures`. It creates the temporary smoke IAM role,
  service account, and EKS Pod Identity association for
  `pod-identity-smoke-test/aws-caller`. The example in
  `examples/workload-iam/pod-identity-service-role` can either create a dedicated role or
  bind an existing role.
- The role must trust `pods.eks.amazonaws.com`. Any workload-specific AWS
  permissions should be scoped to the service's exact resources.

Linux:

```bash
./scripts/smoke/run.sh --environment dev --test pod-identity-role --action run
./scripts/smoke/run.sh --environment dev --test pod-identity-role --action cleanup
```

Windows PowerShell:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test pod-identity-role -Action run
.\scripts\smoke\run.ps1 -Environment dev -Test pod-identity-role -Action cleanup
```

Expected log output includes the assumed role ARN and:

```text
Value     |  <cloudwatch-metric-value>
pod-identity-role-ok
```
