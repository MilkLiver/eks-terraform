# CI Security Checks

This repository uses GitHub Actions for source validation, IaC policy checks,
and supply-chain inventory.

## Pull Request Checks

Every pull request to `develop` or `main` runs these checks:

- `Super-Linter`: validates shell, Terraform, YAML, Markdown, and related files.
- `Terraform`: runs Terraform format and validation checks.
- `Checkov`: scans Terraform IaC policy with `soft_fail = false`.
- `Gitleaks`: scans the repository for hardcoded secrets.
- `Syft SBOM`: generates repository SBOM artifacts for supply-chain inventory
  and scans them with Grype for vulnerabilities.
- `Infracost`: estimates Terraform costs from the repository's Infracost
  project configuration.

Pushes to `develop` and `main` run the same checks. The workflows can also be
started manually with `workflow_dispatch`.

## Checkov

Checkov runs against the full repository with the Terraform framework enabled.
It writes both CLI output and JSON output. The GitHub Actions job summary shows:

- passed checks,
- failed checks,
- skipped checks,
- scanned resources,
- parsing errors,
- every failed check when failures exist.

The failed-check list is intentionally complete. If the list becomes long, fix
the underlying Terraform issue instead of hiding checks. Any proposal to skip,
disable, or weaken a check requires explicit approval.

## Terraform Format and Validate

The Terraform workflow installs Terraform with HashiCorp's official
`setup-terraform` action, then runs:

- `terraform fmt -check -recursive -diff`
- `terraform init -backend=false -input=false`
- `terraform validate -no-color`

Validation is intentionally backend-disabled so CI can check syntax, provider
schemas, and module wiring without reading or writing Terraform state and
without deploying AWS resources. The job summary lists each Terraform directory
and whether initialization and validation passed.

## Secret Scan

The Gitleaks workflow uses the official Gitleaks Action to run the Gitleaks CLI
against the repository with full Git history available. Pull request comments
are disabled to avoid noisy automation comments; the GitHub Actions job summary
and uploaded artifact remain enabled for review. The workflow grants
`pull-requests: read` because the action reads the pull request commit list
when it runs on pull request events.

## SBOM

The Syft SBOM workflow uses Anchore SBOM Action, which runs Syft, to scan the
repository source directory. It creates two artifact files:

- `eks-terraform.cyclonedx.json`
- `eks-terraform.spdx.json`

The workflow uploads SBOM and Grype JSON reports as the
`eks-terraform-syft-grype-reports` GitHub Actions artifact with a 30-day
retention period. These files are generated pipeline artifacts and should not
be committed to the repository unless a release policy explicitly requires
committed SBOMs.

The Syft SBOM job summary includes the format, filename, package or component
count, SHA256 digest, scanner name, and commit SHA. Grype scans the generated
SPDX SBOM and writes a vulnerability summary with severity counts and every
matched vulnerability when findings exist.

The workflow fails when Grype finds a high or critical vulnerability. Lower
severity findings are listed for triage but do not block the pull request by
default.

The workflow only needs `contents: read` because it scans repository content
and uploads a workflow artifact. It does not need AWS credentials or GitHub
code-scanning permissions.
The workflow pins Node.js 24-compatible action releases to avoid deprecated
GitHub Actions runtime warnings.

## Infracost

The Infracost workflow uses the Infracost CLI to estimate Terraform resource
costs from `infracost.yml`. It scans the reusable platform root modules that
create cost-bearing AWS resources:

- `stacks/core` with `environments/dev/common.tfvars.example` and
  `environments/dev/core.tfvars.example`
- `stacks/state-backend` with `environments/dev/common.tfvars.example` and
  `environments/dev/state-backend.tfvars.example`
- `stacks/addons` with `environments/dev/common.tfvars.example` and
  `environments/dev/addons.tfvars.example`
- `stacks/core` with `environments/uat/common.tfvars.example` and
  `environments/uat/core.tfvars.example`
- `stacks/state-backend` with `environments/uat/common.tfvars.example` and
  `environments/uat/state-backend.tfvars.example`
- `stacks/addons` with `environments/uat/common.tfvars.example` and
  `environments/uat/addons.tfvars.example`
- `stacks/core` with `environments/prod/common.tfvars.example` and
  `environments/prod/core.tfvars.example`
- `stacks/state-backend` with `environments/prod/common.tfvars.example` and
  `environments/prod/state-backend.tfvars.example`
- `stacks/addons` with `environments/prod/common.tfvars.example` and
  `environments/prod/addons.tfvars.example`

Terraform remains defined once under `stacks/`; Infracost compares environments
by swapping only the environment-specific common and stack variable files.

The workflow requires the repository secret
`INFRACOST_CLI_AUTHENTICATION_TOKEN`. It fails with a clear summary if the
secret is missing, so the repository owner can configure the secret before
making `Infracost cost estimate` a required status check. The job is attached
to the `ci` GitHub environment so secret use is explicit in the workflow.

Infracost's current CLI uses `infracost scan` and requires
`INFRACOST_CLI_AUTHENTICATION_TOKEN` for non-interactive CI/CD environments.
Do not reuse older `INFRACOST_API_KEY` secrets when migrating to this CLI flow;
generate a fresh CI token from the current Infracost setup flow.

The Infracost report is uploaded as the `eks-terraform-infracost-report`
artifact with a 30-day retention period.

The GitHub Actions job summary includes the standard Infracost scan summary and
also expands failing FinOps and tagging policies into tables. Each table shows
the affected Infracost project, policy name, failed resource count, sample
resources, and the policy message so reviewers can see why a check failed
without downloading the JSON artifact first.

Current environment names are `dev`, `uat`, and `prod`. Keep these values in
`environments/<env>/common.tfvars` because they are used for
environment-specific naming and reusable stack behavior. If an Infracost
tagging policy enforces a different allowed-value set such as `Dev`, `Stage`,
and `Prod`, adjust the Infracost Governance policy to accept this repository's
`dev`, `uat`, and `prod` environment values instead of changing Terraform
environment names.

The repository examples include the shared `Service` tag because it is useful
for FinOps allocation and commonly required by Infracost tagging policies.
State backend buckets also attach an HTTPS-only bucket policy whenever the
state backend is enabled, even when no optional allowed-principal list is
configured.

## Proposed OPA and Conftest Policies

OPA and Conftest are not enabled yet. If we add them later, the best first
policies for this repository are:

- Deny public EKS API endpoints unless an explicit break-glass variable is set.
- Deny EC2 security group ingress from `0.0.0.0/0` and `::/0`, except approved
  public load balancer listener ports.
- Require `Project`, `ProjectId`, and `Environment` tags on taggable AWS
  resources.
- Require EKS control plane audit logs to remain enabled.
- Require EKS worker nodes to use private subnets.
- Require S3 state buckets to use encryption, versioning, public access block,
  and lifecycle controls.
- Require workload AWS access to use EKS Pod Identity or IRSA instead of node
  instance profile permissions.
- Warn when non-production NAT gateway strategy is `one_per_az`; deny when
  production NAT gateway strategy is `single`.
- Deny broad IAM policy statements with `Action = "*"` or `Resource = "*"`
  unless an approved exception field exists with a ticket reference.

These are better as Terraform plan JSON policies rather than raw HCL-only
policies because plan JSON can evaluate the final resolved values after modules,
locals, and variables are applied.

## Official References

- GitHub Actions job summaries:
  <https://docs.github.com/en/actions/using-workflows/workflow-commands-for-github-actions>
- GitHub Actions workflow artifacts:
  <https://docs.github.com/en/actions/how-tos/writing-workflows/choosing-what-your-workflow-does/storing-and-sharing-data-from-a-workflow>
- GitHub `actions/upload-artifact`:
  <https://github.com/actions/upload-artifact>
- HashiCorp `setup-terraform`:
  <https://github.com/hashicorp/setup-terraform>
- HashiCorp Terraform fmt and validate:
  <https://developer.hashicorp.com/terraform/cli/code>
- Gitleaks:
  <https://github.com/gitleaks/gitleaks>
- Gitleaks Action:
  <https://github.com/gitleaks/gitleaks-action>
- Infracost GitHub Actions:
  <https://www.infracost.io/docs/integrations/github_actions/>
- Infracost config file:
  <https://www.infracost.io/docs/features/config_file/>
- Open Policy Agent Terraform:
  <https://www.openpolicyagent.org/docs/latest/terraform/>
- Open Policy Agent Conftest:
  <https://www.openpolicyagent.org/ecosystem/entry/conftest>
- Anchore SBOM Action:
  <https://github.com/anchore/sbom-action>
- Anchore Scan Action:
  <https://github.com/anchore/scan-action>
- Anchore SBOM generation:
  <https://oss.anchore.com/docs/guides/sbom/>
- Syft output formats:
  <https://oss.anchore.com/docs/guides/sbom/formats/>
- Grype vulnerability scanner:
  <https://github.com/anchore/grype>
