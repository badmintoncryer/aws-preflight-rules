# aws-preflight-rules

Rules for AWS configurations that pass every static check but are rejected when you deploy them.
One rule set, two tools:

- [cdk-preflight](https://github.com/badmintoncryer/cdk-preflight) runs them on `cdk synth`.
- [tf-preflight](https://github.com/badmintoncryer/terraform-provider-preflight) runs them on `terraform plan`.

A rule is fixed here once, and both tools pick it up. You normally use one of the tools, not this repository.

## Layout

```
rules/<service>/<rule-id>/
  rule.rego                      the check
  meta.yaml                      source, evidence from a real deployment, affected types
  templates/fail.template.json   must be flagged
  templates/pass.template.json   must not be flagged
rules/_lib/                      helpers shared by rules
rules/terraform/                 rules for what only the Terraform provider has or rejects
model/                           the names that rules may use, beyond those of CloudFormation
scripts/, test/                  validation, bundling, sweeps over the rules, and their tests
bench/                           deploys the fail templates in a real account to prove them
```

Rules are written against one model of AWS settings. A name is the one of CloudFormation if it has the setting (`AWS::SQS::Queue`,
`Properties.RedrivePolicy`), and the one of the AWS API if it does not ([model/](model/README.md)). Each tool turns its input into that shape,
so a rule is written once. Where it works is decided by a test, not declared here.

A rule holds for every tool when the AWS service itself says no, which is nearly always. The exceptions carry `rejectedBy: cloudformation`
or `rejectedBy: provider` in `meta.yaml`. The latter live in `rules/terraform/`, read the Terraform type directly (`aws_...`), and their ids start with `tf-`.

## The bundle

`npm run bundle` checks every rule and writes `dist/rules.json`, the only file the tools read:

```jsonc
{
  "schemaVersion": 1,
  "version": "0.1.0",
  "libs": [{ "name": "_lib/value", "rego": "..." }],   // load these first
  "rules": [{ "id": "pf-...", "service": "sqs", "severity": "ERROR", "resourceTypes": ["AWS::SQS::Queue"], "rego": "...", ... }],
  // rules may also have "rejectedBy", and "cfn": false when CloudFormation has none of the types
  "extra": { "AWS::S3::Object": { ... } }              // names that CloudFormation does not have, from model/extra.yaml
}
```

Adding rules raises the minor version. An upgrade can therefore flag a configuration that passed before.

## Development

```console
$ npm ci
$ npm run model               # every name in the rules is one of CloudFormation or the AWS API
$ npm run api                 # model/api, the limits of the AWS API, is whole
$ npm run bundle              # validate the rules and write dist/rules.json
$ npm test                    # every fail template fires, every pass template stays silent
$ npm test -- sqs             # one service
$ npm run build               # everything that needs no AWS account
$ npm run terraform -- <id>   # what a rule does on Terraform (docs/terraform.md)
```

[AGENTS.md](AGENTS.md) is the full guide to finding, writing and proving a rule. `.claude/skills/` has the same as steps for Claude Code.

Apache-2.0
