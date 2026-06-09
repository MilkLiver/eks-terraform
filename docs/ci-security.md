# CI Security Checks

This repository uses GitHub Actions for source validation, IaC policy checks,
and supply-chain inventory.

## Pull Request Checks

Every pull request to `develop` or `main` runs these checks:

- `Super-Linter`: validates shell, Terraform, YAML, Markdown, and related files.
- `Checkov`: scans Terraform IaC policy with `soft_fail = false`.
- `Syft SBOM`: generates repository SBOM artifacts for supply-chain inventory
  and scans them with Grype for vulnerabilities.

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

## Official References

- GitHub Actions job summaries:
  <https://docs.github.com/en/actions/using-workflows/workflow-commands-for-github-actions>
- GitHub Actions workflow artifacts:
  <https://docs.github.com/en/actions/how-tos/writing-workflows/choosing-what-your-workflow-does/storing-and-sharing-data-from-a-workflow>
- GitHub `actions/upload-artifact`:
  <https://github.com/actions/upload-artifact>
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
