# Smoke Test Guide

Smoke tests validate one platform capability at a time. Test assets are kept
under `tests/smoke`; each capability separates Kubernetes manifests from
executable helper scripts. The common runner lives under `scripts/smoke`.

## Ingress

Capability:

- AWS Load Balancer Controller can reconcile an Ingress.
- Public subnet tags are correct.
- An internet-facing ALB can be provisioned for short-lived testing.

Run:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test ingress -Action run
```

Cleanup:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test ingress -Action cleanup
```

Expected evidence:

- Ingress has an ALB address.
- ALB state is `active`.
- HTTP check returns `200`.

## StorageClass

Capability:

- `gp3` dynamic EBS PVC provisioning works.
- `efs-sc` dynamic EFS access point provisioning works.
- Pods can mount the PVCs and write data.

Run:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test storageclass -Action run
```

Cleanup:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test storageclass -Action cleanup
```

Expected evidence:

- gp3 PVC is `Bound`.
- EFS PVC is `Bound`.
- gp3 writer pod logs `gp3-ok`.
- EFS writer pod logs `efs-ok`.

Because `efs-sc` uses `Retain`, disposable EFS PVs and access points can remain
after namespace deletion. Delete released test PVs and matching EFS access
points during cleanup.

## Parameter Store

Capability:

- One ServiceAccount can assume its own IAM role through EKS Pod Identity.
- The role can read only its assigned SSM Parameter path.

Prerequisite:

```powershell
.\tests\smoke\pod-identity-fixtures\scripts\apply-windows.ps1 -Environment dev -Profile <aws-profile>
```

Run:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test parameter-store -Action run
```

Expected evidence:

- Pod uses ServiceAccount `parameter-reader`.
- Pod has EKS Pod Identity credential environment variables.
- Pod log prints the parameter value, for example `parameter-store-value=parameter-store-smoke-value`.
- Pod log contains `parameter-store-ok`.

## Generic Service IAM Role

Capability:

- One ServiceAccount can assume a workload-specific AWS IAM role.
- The role can call the exact AWS APIs granted by its policy.

Run:

```powershell
.\scripts\smoke\run.ps1 -Environment dev -Test pod-identity-role -Action run
```

Expected evidence:

- Pod uses ServiceAccount `aws-caller`.
- Pod log shows an assumed-role ARN for `eks-platform-dev-service-role-smoke`.
- Pod log prints a CloudWatch metric value from `GetMetricData`.
- Pod log contains `pod-identity-role-ok`.
