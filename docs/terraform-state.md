# Terraform State And Team Collaboration

## Goal

Terraform state must be safe for multiple engineers and CI/CD runners. This project supports local state by default and an optional AWS remote state backend using:

- Amazon S3 for state storage
- S3 native lockfile for state locking
- AWS KMS for state encryption
- S3 versioning for recovery
- S3 public access block and bucket-owner-enforced object ownership

Terraform's S3 backend now supports native state locking with `use_lockfile = true`. DynamoDB-based locking is deprecated in Terraform's S3 backend and should only be kept temporarily when migrating older Terraform versions.
This project does not create a DynamoDB lock table. New environments should use local state by default or S3 with native lock files when shared state is required.

## Important Terraform Limitation

Terraform backend configuration cannot use variables, `count`, or conditionals. Because of that, remote state is enabled operationally, not through a normal Terraform variable inside `backend "s3"`.

This repository handles that in two parts:

1. `stacks/state-backend` optionally creates the S3 bucket and KMS key.
2. `backend.s3.tf.example` and `backend.hcl.example` files are provided in each stack directory. When remote state is approved, copy/fill these values and run `terraform init -backend-config=backend.hcl`.

## Default Mode

By default, `core` and `addons` do not force remote backend usage. This keeps local validation simple:

```bash
terraform init -backend=false
terraform validate
```

## Enable Remote State

These steps create AWS resources and must wait for explicit approval.

1. Copy the example variables:

```bash
cp environments/dev/common.tfvars.example environments/dev/common.tfvars
cp environments/dev/state-backend.tfvars.example environments/dev/state-backend.tfvars
```

2. Choose a globally unique `state_bucket_name`.
3. Set `enable_state_backend = true`.
4. After approval, run:

```bash
./scripts/terraform/run.sh --environment dev --stack state-backend --action init
./scripts/terraform/run.sh --environment dev --stack state-backend --action plan --plan-file tfplan
./scripts/terraform/run.sh --environment dev --stack state-backend --action apply --plan-file tfplan
```

5. Enable the S3 backend block for each stack that should use remote state:

```bash
cp stacks/core/backend.s3.tf.example stacks/core/backend.tf
cp stacks/addons/backend.s3.tf.example stacks/addons/backend.tf
```

6. Copy the generated backend config output into:

```text
stacks/core/backend.hcl
stacks/addons/backend.hcl
```

7. Enable remote state per stack after approval:

```bash
terraform -chdir=stacks/core init -backend-config=backend.hcl
terraform -chdir=stacks/addons init -backend-config=backend.hcl
```

## Disable Remote State Creation

Set this in `environments/dev/state-backend.tfvars`:

```hcl
enable_state_backend = false
```

That skips creating S3 and KMS resources in the bootstrap stack. Existing `core` and `addons` stacks can continue using local state or a separately managed backend.

## State Safety Practices

- Keep `force_destroy_state_bucket = false`.
- Use separate state keys per environment and stack.
- Restrict state bucket access with `allowed_principal_arns` when IAM principals are known.
- Keep S3 versioning enabled.
- Use `use_lockfile = true` for S3-native locking.
- Grant `s3:GetObject`, `s3:PutObject`, and `s3:DeleteObject` on `*.tflock` lock files.
- Do not commit `backend.hcl` if it contains account-specific values.
- Do not store secrets directly in Terraform variables or outputs.

## Approval Rule

Creating the state backend, migrating state, running live `plan`, running `apply`, or running `destroy` must not happen automatically. These operations require explicit approval.
