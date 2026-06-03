---
name: terraform-security-and-state
description: Apply this skill for Terraform backend, state, secrets, IAM, encryption, policy, CI validation, drift, plan review, and security-sensitive infrastructure changes.
---

# Terraform Security and State Skill

## Source References

- AWS Terraform Best Practices: https://github.com/aws-samples/aws-terraform-best-practices
- AWS Prescriptive Guidance: https://docs.aws.amazon.com/prescriptive-guidance/latest/terraform-aws-provider-best-practices/structure.html
- Terraform sensitive data guidance: https://developer.hashicorp.com/terraform/language/manage-sensitive-data

## State Rules

1. Shared environments must use remote state with locking.
2. State buckets/tables must be encrypted and access-controlled.
3. Never store state in the repository.
4. Never output secrets or credentials.
5. Treat Terraform state as sensitive because it can contain rendered secrets and resource attributes.
6. Backend migration must be explicit and documented.
7. Do not change backend configuration casually in feature work.

## Secrets Rules

- Do not put secrets in `.tfvars`, code, outputs, logs, README examples, or test fixtures.
- Prefer secret references from AWS Secrets Manager, SSM Parameter Store, or workload identity mechanisms.
- Use `sensitive = true` for variables and outputs that may expose sensitive data, but remember this does not encrypt state.
- Avoid `local-exec` or `external` data sources that print sensitive values.

## IAM Rules

- Use least privilege.
- Prefer specific actions, resources, and conditions over wildcards.
- Use separate roles for separate responsibilities.
- Use short-lived credentials and role assumption.
- For EKS workloads, prefer IRSA or EKS Pod Identity rather than node instance profile permissions.

## Policy and Validation

When possible, run or recommend:

```bash
terraform fmt -recursive
terraform validate
tflint
trivy config .
checkov -d .
terraform plan -out=tfplan
```

For high-risk changes, review the plan for:

- Resource replacement.
- Destructive changes.
- Public exposure.
- IAM privilege expansion.
- Encryption removal.
- Logging/audit removal.
- State backend changes.

## Safe Defaults

- Encryption enabled.
- Public access disabled.
- Deletion protection enabled for production stateful systems when supported.
- Log retention explicit.
- Sensitive outputs avoided.
- Immutable or versioned artifacts where practical.
