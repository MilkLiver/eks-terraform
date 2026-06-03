---
name: aws-terraform-best-practices
description: Apply this skill for any Terraform work that creates, changes, reviews, or documents AWS infrastructure. Use it for AWS provider usage, module source choices, tagging, versioning, CI checks, and general AWS IaC quality. Do not use it for non-AWS Terraform unless another Terraform skill is more specific.
---

# AWS Terraform Best Practices Skill

## Source References

- AWS Terraform Best Practices: https://github.com/aws-samples/aws-terraform-best-practices
- AWS Prescriptive Guidance: https://docs.aws.amazon.com/prescriptive-guidance/latest/terraform-aws-provider-best-practices/structure.html
- Terraform documentation: https://developer.hashicorp.com/terraform/docs

## Core Rules

When editing AWS Terraform:

1. Prefer official AWS guidance and HashiCorp Terraform documentation.
2. Keep code readable, reviewable, and DRY without hiding important architecture behind excessive abstraction.
3. Use explicit provider requirements in `versions.tf`.
4. Configure providers only in root modules, not reusable child modules.
5. Pin external module sources by registry version, release tag, or immutable commit hash depending on supply-chain risk.
6. Use default tags or a repository-wide tagging strategy.
7. Use least privilege for IAM.
8. Avoid hardcoded account IDs, regions, ARNs, credentials, and environment-specific constants unless they are intentionally local to an environment.
9. Put non-sensitive environment-specific values in `envs/<env>/terraform.tfvars` or the repository's equivalent pattern.
10. Never commit secrets.

## Required Checks

When possible, run:

```bash
terraform fmt -recursive
terraform init -backend=false
terraform validate
tflint
trivy config .
```

If the backend or provider authentication prevents validation, explain exactly which check could not run and why.

## AWS Provider Pattern

Use a root-level provider configuration similar to:

```hcl
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.default_tags
  }
}
```

For reusable modules, declare `required_providers` but do not configure `provider "aws"`.

## Module Source Policy

Use this order of preference:

1. Local path for modules tightly coupled to the same repository.
2. Private registry for organization-approved reusable modules.
3. AWS-maintained or official modules where available.
4. High-trust public modules only when justified.
5. Public VCS modules pinned to immutable commit hash when supply-chain risk matters.

Do not use floating branches such as `main` or `master` for production module sources.

## Review Heuristics

Flag issues when you see:

- No `required_version` or `required_providers`.
- Provider configuration inside reusable modules.
- No state backend strategy for shared environments.
- Broad IAM actions such as `*` without justification.
- Public S3 buckets, public security groups, or public subnets without explicit requirement.
- Missing encryption settings for stateful services.
- Missing tags.
- Unclear module inputs or outputs.
- Repeated literals that should be locals.
- Variables exposed without a concrete variation use case.
