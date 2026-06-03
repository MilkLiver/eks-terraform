---
name: terraform-module-design
description: Apply this skill when designing, creating, reviewing, or refactoring Terraform modules, module inputs, outputs, version constraints, examples, abstraction boundaries, or reusable infrastructure components.
---

# Terraform Module Design Skill

## Source References

- AWS Prescriptive Guidance structure and modularity: https://docs.aws.amazon.com/prescriptive-guidance/latest/terraform-aws-provider-best-practices/structure.html
- AWS Terraform Best Practices: https://github.com/aws-samples/aws-terraform-best-practices
- Terraform module documentation: https://developer.hashicorp.com/terraform/language/modules

## Module Design Principles

1. Create modules around logical capabilities, not individual resources.
2. Do not wrap a single resource unless the module adds a real policy, security, lifecycle, or architectural abstraction.
3. Prefer composable modules over deeply nested modules.
4. Keep module inputs minimal and intentional.
5. Expose variables only when values must vary by environment, caller, or instance.
6. Use `locals` for repeated constants or derived expressions that do not need to be caller-controlled.
7. Every input variable must have an explicit type and description.
8. Required variables should omit defaults. Optional variables should have safe, meaningful defaults when possible.
9. Avoid empty string defaults unless empty is a valid semantic value accepted by the target API.
10. Outputs should reference attributes from resources, not simply pass through input variables.

## Required Module Files

Reusable modules should include:

```text
main.tf
variables.tf
outputs.tf
versions.tf
README.md
examples/
```

Add `locals.tf`, `data.tf`, `iam.tf`, or service-specific files only when they improve readability.

## Provider Rules

- Reusable modules must declare `required_providers` in `versions.tf`.
- Reusable modules must not configure provider blocks such as region, assume role, endpoints, or default tags.
- Provider aliases may be accepted through the calling module when needed.

## Versioning Rules

For shared modules:

- Use semantic versioning tags.
- Treat variable removal, output removal, type changes, and behavior changes as breaking changes.
- Treat adding an optional variable with a default as backward-compatible.
- Document upgrade notes for breaking changes.

## Anti-Patterns

Flag or avoid:

- `module "s3_bucket"` that only wraps `aws_s3_bucket` without added policy or lifecycle semantics.
- Large object variables that obscure the module contract.
- Boolean explosion such as many `enable_*` flags that create unclear behavior.
- Outputs that expose secrets.
- Provider configuration inside child modules.
- Hidden dependencies created through strings instead of resource references.
- Overuse of `depends_on` where resource references would create dependency order naturally.
