# Deployment Guide

## Repository Shape

Terraform code is defined once under `stacks/`:

- `stacks/core`: AWS infrastructure, EKS, node groups, storage, observability, and bastion.
- `stacks/addons`: Kubernetes and Helm resources that require Kubernetes API access.
- `stacks/state-backend`: optional S3/KMS state backend bootstrap.
- `tests/smoke/pod-identity-fixtures/terraform`: test-only IAM, SSM Parameter, and Pod Identity resources for smoke validation.

Environment-specific values live under `environments/<env>/`:

- `common.tfvars.example`
- `core.tfvars.example`
- `addons.tfvars.example`
- `state-backend.tfvars.example`

The repository includes examples for:

- `environments/dev`
- `environments/uat`
- `environments/prod`

Do not duplicate Terraform root modules per environment. Use the same
`stacks/core`, `stacks/addons`, and `stacks/state-backend` code for every
environment, and change behavior only through the environment variable files.

Smoke fixture values live with the smoke tests under
`tests/smoke/pod-identity-fixtures/tfvars/`.

Copy `common.tfvars.example` and the relevant stack `.tfvars.example` file to
`.tfvars` for local use. Real `*.tfvars` files are ignored by Git, including
smoke fixture tfvars that may contain account-specific role ARNs.

Set shared values such as `aws_region`, `project`, `environment`, and common
business tags in `common.tfvars`. Keep stack-specific values such as
`project_id`, CIDR ranges, generated addon outputs, and state bucket names in
the stack tfvars file. The platform uses AWS provider `default_tags`, so
taggable AWS resources inherit these values automatically.

## One-Command Apply

The recommended workstation flow is:

```powershell
.\scripts\platform\apply.ps1 -Environment dev -Profile <aws-profile>
```

Linux:

```bash
./scripts/platform/apply.sh --environment dev --profile <aws-profile>
```

Use `-Environment uat` or `-Environment prod` after copying and reviewing that
environment's `common.tfvars.example` and stack `.tfvars.example` files.
Production values should be reviewed before every apply, especially node
scaling, NAT strategy, budget, access entries, and log retention.

The wrapper performs:

1. `core` init, validate, plan, apply.
2. Reads core outputs.
3. Generates `environments/dev/addons.generated.tfvars`.
4. Starts an SSM port-forward from `127.0.0.1:9443` to the private EKS API through the bastion.
5. `addons` init, validate, plan, apply.
6. Stops the local SSM tunnel.

The split remains intentional: a private-only EKS endpoint cannot be contacted
by Kubernetes or Helm providers until the cluster and private network path
exist. The wrapper makes that multi-phase dependency a single operator command.

## One-Command Destroy

```powershell
.\scripts\platform\destroy.ps1 -Environment dev -Profile <aws-profile>
```

Linux:

```bash
./scripts/platform/destroy.sh --environment dev --profile <aws-profile>
```

The wrapper performs:

1. Starts an SSM tunnel if core outputs are available.
2. Destroys `addons`.
3. Stops the local SSM tunnel.
4. Destroys `core`.

Smoke test resources are intentionally separate. Clean smoke namespaces with
`scripts/smoke`, and destroy Pod Identity smoke fixtures with
`tests/smoke/pod-identity-fixtures/scripts/destroy-windows.ps1` or
`destroy-linux.sh`.

## Manual Stack Commands

Use these when you need finer control:

```powershell
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action init
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action validate
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action plan -PlanFile tfplan
.\scripts\terraform\run.ps1 -Environment dev -Stack core -Action apply -PlanFile tfplan
```

For Linux:

```bash
./scripts/terraform/run.sh --environment dev --stack core --action init
./scripts/terraform/run.sh --environment dev --stack core --action validate
./scripts/terraform/run.sh --environment dev --stack core --action plan --plan-file tfplan
./scripts/terraform/run.sh --environment dev --stack core --action apply --plan-file tfplan
```

The Terraform wrapper automatically loads `environments/<env>/common.tfvars`
or `common.tfvars.example` before the stack-specific tfvars file. If you pass
`--var-file`, the wrapper still loads the common file first, then the explicit
file.

PowerShell accepts multiple explicit var files as an array:

```powershell
.\scripts\terraform\run.ps1 `
  -Environment dev `
  -Stack core `
  -Action plan `
  -VarFile @("../../environments/dev/core.tfvars", "../../overrides/local.tfvars")
```

Linux accepts repeated `--var-file` arguments:

```bash
./scripts/terraform/run.sh \
  --environment dev \
  --stack core \
  --action plan \
  --var-file ../../environments/dev/core.tfvars \
  --var-file ../../overrides/local.tfvars
```

For `prod`, apply and destroy require an explicit production confirmation flag.
This applies even when applying a saved plan file because Terraform saved-plan
apply is non-interactive.

```powershell
.\scripts\terraform\run.ps1 `
  -Environment prod `
  -Stack core `
  -Action apply `
  -ConfirmProduction
```

```bash
./scripts/terraform/run.sh \
  --environment prod \
  --stack core \
  --action apply \
  --confirm-production
```

## Private Endpoint Access

For local addons operations, start a tunnel manually when not using the platform wrapper:

```powershell
.\scripts\aws\start-eks-ssm-tunnel.ps1 `
  -BastionInstanceId <bastion-instance-id> `
  -EksEndpointHost <private-eks-api-host> `
  -Profile <aws-profile>
```

Then set the addons variables:

```hcl
kubernetes_api_endpoint_override = "https://127.0.0.1:9443"
kubernetes_api_skip_tls_verify   = true
kubernetes_auth_role_arn         = "arn:aws:iam::<account-id>:role/eks-platform-dev-cluster-admin"
```

All profile names, account IDs, ARNs, and hostnames in this document are examples.
Do not commit real identifiers from production or internal environments.

## State

Local state is the default. For team work, bootstrap S3 state with:

```powershell
.\scripts\terraform\run.ps1 -Environment dev -Stack state-backend -Action init
.\scripts\terraform\run.ps1 -Environment dev -Stack state-backend -Action plan -PlanFile tfplan
.\scripts\terraform\run.ps1 -Environment dev -Stack state-backend -Action apply -PlanFile tfplan
```

Then configure the desired stack backend using the stack's `backend.s3.tf.example`
and `backend.hcl.example`. Use S3 native lockfiles with `use_lockfile = true`;
do not use DynamoDB locking.
