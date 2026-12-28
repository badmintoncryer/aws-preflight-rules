# What a rule does on Terraform

Every rule here also serves terraform-provider-preflight, which turns a `terraform plan` into the CloudFormation shape and runs the
same Rego. Nothing is declared in `meta.yaml`: whether a rule works there is measured. To see it before a rule is merged:

```console
$ git clone https://github.com/badmintoncryer/terraform-provider-preflight ../terraform-provider-preflight
$ npm ci --prefix ../terraform-provider-preflight
$ npm run -s terraform -- pf-sqs-fifo-name-suffix pf-ecs-ephemeral-storage-range
```

The table goes in the PR body. `build.yml` also shows it for the rules that a PR touches. How to read it:

| Result | Meaning | What to do |
| --- | --- | --- |
| works | The fail template still fires and the pass templates stay silent after a trip to Terraform and back | Nothing |
| works, skipped with hashicorp/aws X or later | The provider itself has the same check since X | Nothing. The rule still helps on CloudFormation |
| does not work, a whole resource is lost | Terraform has no such resource, or the mapping does not know it yet | Nothing for a new type: the next intake builds its mapping. If Terraform has the resource under an unusual name, add it to `mapping/overrides.yaml` there |
| does not work, some properties are lost | Terraform has no such setting, or it has another name or shape | Look the setting up in the provider's docs. If it exists, add it to `mapping/overrides.yaml` there |
| does not work, also fires on a pass template | The rule fires when something is missing, and what satisfies it was lost on the way | The same as above. If it cannot be mapped, leave it. Not used is better than wrong |
| off | A person turned it off, for the reason shown | Read the reason |
| held | It stopped an example of terraform-aws-modules that is known to be fine | Find out who is wrong, see `mapping/held.yaml` there |

A result that is not "works" never blocks a PR here. Do not bend a rule to make it work on Terraform: the mapping is the place for the difference.

## Values that Terraform writes differently

- Rules read values as CloudFormation writes them. If Terraform only spells it differently (`"ENABLED"` and `true`), that belongs in the mapping.
- A value that is unknown until apply reaches the rule the way an unresolved `Fn::GetAtt` does. A rule that handles references correctly in
  CloudFormation handles this too, so `npm run reference-sweep` is worth running.
- The message and the fix are shown to Terraform users with the property names replaced by the Terraform ones. Write the property path as it is
  (`RedrivePolicy.maxReceiveCount`), so that it can be replaced.

## A setting that CloudFormation does not have

If the AWS API has it, add its name to [model/extra.yaml](../model/README.md) and write the rule like any other, with an id that starts with `pf-`.
The Terraform side finds most of the matching attributes by itself. What it does not find goes in `mapping/overrides.yaml` there.
The templates use the names of the model, although CloudFormation could not deploy them. The proof is a `terraform apply`:

```yaml
repro:
  method: real-deploy
  evidence: "bench 2027-01-05 us-east-1 (Terraform 1.17.3, hashicorp/aws 6.75.0): <what was applied> -> <the error>; <the passing case> -> created"
```

`monthly-verify` skips these rules, because it deploys templates.

## Something that only the provider rejects

It goes in `rules/terraform/` with `rejectedBy: provider` and an id that starts with `tf-`, and reads the Terraform type directly (`aws_db_instance`).
cdk-preflight skips it. The bar is the same as for every other rule: evidence from a real run, a fail and a pass template.

## After the merge

terraform-provider-preflight takes in new rules once a day (its `intake` workflow). It rebuilds the mapping, repeats the measurement above, and
runs the new rules on about 100 examples of terraform-aws-modules. What passes goes to its `main`. A release there is made by hand.
