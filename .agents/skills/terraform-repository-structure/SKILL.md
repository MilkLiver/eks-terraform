---
name: terraform-repository-structure
description: Apply this skill when creating, reviewing, or refactoring Terraform repository layout, file organization, environment folders, examples, docs, helper scripts, templates, static files, or module packaging.
---

# Terraform Repository Structure Skill

## Source References

- AWS Prescriptive Guidance structure: https://docs.aws.amazon.com/prescriptive-guidance/latest/terraform-aws-provider-best-practices/structure.html
- AWS Terraform Best Practices: https://github.com/aws-samples/aws-terraform-best-practices
- Terraform Best Practices: https://www.terraform-best-practices.com/

## Preferred Root Module Layout

Use this layout unless the repository already has a strong convention:

```text
.
├── AGENTS.md
├── README.md
├── data.tf
├── locals.tf
├── main.tf
├── outputs.tf
├── providers.tf
├── variables.tf
├── versions.tf
├── terraform.tfvars.example
├── envs/
│   ├── dev/terraform.tfvars
│   ├── test/terraform.tfvars
│   └── prod/terraform.tfvars
├── modules/
├── examples/
├── scripts/
├── helpers/
├── files/
└── templates/
```

## File Responsibilities

- `main.tf`: primary resource and module declarations. For complex resources, split only when it improves readability.
- `variables.tf`: input variables with explicit types and descriptions.
- `outputs.tf`: outputs that reference real resource attributes.
- `locals.tf`: shared derived expressions and naming/tagging composition.
- `versions.tf`: Terraform and provider requirements.
- `providers.tf`: root provider configuration only.
- `data.tf`: data sources only when they are numerous or globally reused.
- `envs/<env>/terraform.tfvars`: non-sensitive environment-specific values.
- `examples/`: runnable usage examples.
- `modules/`: nested modules. A nested module with `README.md` is treated as externally consumable; without `README.md`, it is internal.
- `scripts/`: scripts called by Terraform only when the provider cannot represent the desired behavior.
- `helpers/`: operational helper scripts not called by Terraform.
- `files/`: static files referenced by Terraform.
- `templates/`: `.tftpl` files used by `templatefile()`.

## Organization Rules

1. Do not split by AWS service name by default. Keep related architecture in `main.tf` unless a section exceeds roughly 150 lines or has a clear lifecycle boundary.
2. Avoid deeply nested module trees. Keep module inheritance flat, preferably no more than one or two levels.
3. Use relative module paths for modules that are part of the same repository package.
4. Examples should use the external module source syntax that real consumers would use, not local paths, when intended to be copied.
5. Generate or maintain README documentation for inputs, outputs, assumptions, and usage.
6. Keep `.gitignore`, `CODEOWNERS`, `CONTRIBUTING.md`, and pre-commit configuration when this is a shared module repository.

## Documentation Expectations

Every reusable module should document:

- Purpose and scope.
- Architecture diagram or resource relationship summary when useful.
- Inputs and outputs.
- Examples.
- Provider and Terraform version requirements.
- Security assumptions.
- Known limitations.
