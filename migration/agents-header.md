<!-- Copied from cdk-preflight every day by scripts/sync.ts until the migration is over. Edit it there, except for this header (migration/agents-header.md). -->

> **You are in aws-preflight-rules.** The guide below was written in cdk-preflight, when the rules lived there. It applies here with these differences:
>
> - **Until the migration is over, change rules in cdk-preflight.** Everything listed in `cdk-preflight.files`, and `rules/` except `rules/terraform/`, is overwritten by the daily copy. See [migration/README.md](migration/README.md).
> - **Two tools use the rules:** cdk-preflight on `cdk synth` and terraform-provider-preflight on `terraform plan`. After the local gates, look at what a new rule does on Terraform: [docs/terraform.md](docs/terraform.md).
> - **What is not here:** the CDK plugin (`src/index.ts`, `src/cli.ts`), the opt-in quota check, `bundle-docs` and everything about releasing the npm and PyPI packages. `src/private/` holds only a copy of how cdk-preflight runs a rule.
> - **Commands** are npm scripts: `npm run <name> -- <arguments>`. `npm run build` runs all local checks.
> - **On a branch without AWS credentials,** dispatch `monthly-verify` on `main` with `branch: <your branch>`. The AWS role trusts `main` only, so a dispatch on the branch itself is refused.

