# aws-preflight-rules

Rules for AWS configurations that pass every static check but are rejected when you deploy them.
One rule set, two tools:

- [cdk-preflight](https://github.com/badmintoncryer/cdk-preflight) runs them on `cdk synth`.
- [tf-preflight](https://github.com/badmintoncryer/terraform-provider-preflight) runs them on `terraform plan`.

A rule is fixed here once, and both tools pick it up. You normally use one of the tools, not this repository.

> **Status: in migration.** Until cdk-preflight switches over, `rules/` (except `rules/terraform/`) is a daily
> copy of cdk-preflight, so please report and fix those rules
> [there](https://github.com/badmintoncryer/cdk-preflight/issues) for now. CI proves that the bundle rebuilds
> cdk-preflight's rules byte for byte. [How the migration goes](migration/README.md).

## Layout

```
rules/<service>/<rule-id>/
  rule.rego                      the check
  meta.yaml                      source, evidence from a real deployment, affected types
  templates/fail.template.json   must be flagged
  templates/pass.template.json   must not be flagged
rules/_lib/                      helpers shared by rules
rules/terraform/                 rules for resources that CloudFormation does not have
scripts/, test/                  validation, bundling, sweeps over the rules, and their tests
bench/                           deploys the fail templates in a real account to prove them
```

Rules read the CloudFormation shape (`AWS::SQS::Queue`, `Properties.RedrivePolicy`). tf-preflight converts a plan to that
shape, so most rules work for Terraform without a second version. Which ones do is decided by a test there, not declared here.

`rules/terraform/` holds what cannot be said that way. Those rules read the Terraform type directly
(`aws_s3_object`, `Properties.tags`), their ids start with `tf-`, and cdk-preflight skips them.

## The bundle

`npm run bundle` checks every rule and writes `dist/rules.json`, the only file the tools read:

```jsonc
{
  "schemaVersion": 1,
  "version": "0.1.0",
  "libs": [{ "name": "_lib/value", "rego": "..." }],   // load these first
  "rules": [{ "id": "pf-...", "service": "sqs", "severity": "ERROR", "resourceTypes": ["AWS::SQS::Queue"], "rego": "...", ... }]
}
```

Adding rules raises the minor version. An upgrade can therefore flag a configuration that passed before.

## Development

```console
$ npm ci
$ npm run bundle              # validate the rules and write dist/rules.json
$ npm test                    # every fail template fires, every pass template stays silent
$ npm test -- sqs             # one service
$ npm run build               # everything that needs no AWS account
$ npm run terraform -- <id>   # what a rule does on Terraform (docs/terraform.md)
```

[AGENTS.md](AGENTS.md) is the full guide to finding, writing and proving a rule. `.claude/skills/` has the same as steps for Claude Code.

Apache-2.0
