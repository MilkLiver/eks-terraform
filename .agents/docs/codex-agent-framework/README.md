# Codex Agent Pack for AWS / EKS / Terraform

This package contains a production-oriented `AGENTS.md` and a set of Codex Skills for AWS, EKS, and Terraform work.

## Suggested layout

Copy `AGENTS.md` into the root of the target repository.

Copy the `skills/` directories into the Codex skills location supported by your environment, or keep them in a team-shared skills repository and reference them explicitly when starting Codex tasks.

## Included Skills

- `codex-agent-best-practices`
- `codex-task-planning-and-validation`
- `aws-terraform-best-practices`
- `terraform-repository-structure`
- `terraform-module-design`
- `terraform-security-and-state`
- `eks-best-practices`
- `eks-security`
- `eks-networking`
- `eks-autoscaling`
- `eks-reliability-upgrades`
- `eks-cost-optimization`
- `aws-iac-review`

## Additional templates

- `docs/PLANS.md`: plan-first template for non-trivial Codex tasks.
- `docs/code_review.md`: reusable Codex review checklist.
- `.agents/config/codex/config.example.toml`: conservative example for repo-level Codex configuration.

## Source references

- AWS EKS Best Practices Guide: https://docs.aws.amazon.com/eks/latest/best-practices/introduction.html
- AWS Terraform Best Practices sample repo: https://github.com/aws-samples/aws-terraform-best-practices
- AWS Prescriptive Guidance for Terraform AWS Provider Best Practices: https://docs.aws.amazon.com/prescriptive-guidance/latest/terraform-aws-provider-best-practices/structure.html
- Terraform Best Practices: https://www.terraform-best-practices.com/
- OpenAI Codex Best Practices: https://developers.openai.com/codex/learn/best-practices
- OpenAI Custom instructions with AGENTS.md: https://developers.openai.com/codex/guides/agents-md
- OpenAI Agent Skills: https://developers.openai.com/codex/skills
- OpenAI Codex Configuration Reference: https://developers.openai.com/codex/config-reference

## Recommended next additions

For mature production repositories, consider adding more skills for:

- `aws-well-architected-review`
- `kubernetes-production-readiness`
- `iam-and-rbac-least-privilege`
- `observability-slo-runbook`
- `ci-cd-policy-and-supply-chain`
- `cost-governance-finops`
