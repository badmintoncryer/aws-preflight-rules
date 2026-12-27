<!-- Added in aws-preflight-rules (migration/skill-footer.md). The text above is copied from cdk-preflight. -->
## In aws-preflight-rules

- The rules serve cdk-preflight and terraform-provider-preflight. Before the PR, run `npm run terraform -- <rule-id> ...` and put its table in the PR body. [docs/terraform.md](../../../docs/terraform.md) says how to read it and what to do for each result.
- A constraint on a setting that CloudFormation does not have, but Terraform does, goes in `rules/terraform/` with an id that starts with `tf-`.
- To verify a branch without AWS credentials, dispatch on `main`: `gh api -X POST repos/badmintoncryer/aws-preflight-rules/actions/workflows/monthly-verify.yml/dispatches -f ref=main -f 'inputs[branch]=<branch>' -f 'inputs[rules]=<rule-id>'`.
- Commit `rules/**` only. Nothing generated is committed here.
- A number in the name of an old fixture (`pass.573.template.json`) is an issue of cdk-preflight. Name the fixture for an issue of this repository `pass.rules-<issue>.template.json`, so that the two cannot be mixed up.
