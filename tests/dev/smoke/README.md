# Dev Smoke Tests

These manifests are intentionally kept in the repository as reusable validation assets.

## Prerequisites

- The `core` stack has created the private EKS cluster.
- The `addons` stack has installed AWS Load Balancer Controller and the StorageClasses.
- `kubectl` can reach the private EKS API endpoint from a VPC runner, SSM tunnel, VPN, Direct Connect, or another connected network.

## Nginx Ingress

Linux:

```bash
./tests/dev/smoke/linux/run-nginx-ingress.sh
./tests/dev/smoke/linux/cleanup-nginx-ingress.sh
```

Windows PowerShell:

```powershell
.\tests\dev\smoke\windows\run-nginx-ingress.ps1
.\tests\dev\smoke\windows\cleanup-nginx-ingress.ps1
```

The ingress creates an internet-facing ALB for HTTP testing. Delete it after validation.

## StorageClass

Linux:

```bash
./tests/dev/smoke/linux/run-storageclass.sh
./tests/dev/smoke/linux/cleanup-storageclass.sh
```

Windows PowerShell:

```powershell
.\tests\dev\smoke\windows\run-storageclass.ps1
.\tests\dev\smoke\windows\cleanup-storageclass.ps1
```

Expected log output:

```text
gp3-ok
efs-ok
```

Because `efs-sc` uses `Retain`, dynamic EFS PVs can remain after namespace deletion. For disposable smoke tests, delete the released PV and matching EFS access point if one remains.
