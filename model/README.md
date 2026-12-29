# The model that rules are written against

A rule names resource types and properties. Those names come from here, not from a tool:

1. **CloudFormation has it:** its name (`AWS::SQS::Queue`, `Properties.RedrivePolicy`). Nothing to write down.
2. **CloudFormation does not have it, the AWS API does:** the name in the API, listed in [extra.yaml](extra.yaml) with the place it comes from.
3. **Only the Terraform provider has it:** a rule in `rules/terraform/`, with the Terraform name.

```yaml
AWS::IAM::AccountPasswordPolicy: iam#UpdateAccountPasswordPolicyRequest        # a whole resource
AWS::EC2::Instance:                                                            # settings of a resource that CloudFormation has
  InstanceMarketOptions: ec2#RunInstancesRequest$InstanceMarketOptions
AWS::S3::Object:                                                               # a whole resource (*), and one setting from elsewhere
  "*": s3#PutObjectRequest
  Tags: s3#Tagging$TagSet
```

`service#Shape` is a shape in [aws/api-models-aws](https://github.com/aws/api-models-aws), and `$Member` a member of it.

- **The type** is the noun of the operation that creates it: `CreateGrant` makes `AWS::KMS::Grant`.
- **Names start with a capital**, as in CloudFormation, also where the API writes `phoneNumber`.
- **Tags** are always `Tags`, a list of `Key` and `Value`, however the API takes them.
- `service#Shape$Member[Key]` is a key of a map of text, such as the attributes of a topic. The documentation of the member has to name the key.

`npm run model -- --update` looks everything up and writes `extra.json`, which `dist/rules.json` carries for the tools. CI runs `npm run model`
without the network: it fails when `extra.json` is out of date, when a rule or a template uses a name that is in neither place, and when
CloudFormation has caught up.

## When CloudFormation catches up

`npm run model` says which name it is. If CloudFormation uses the same name, delete the line in `extra.yaml`. If it uses another one, also rename it
in the rules that it lists. Then deploy the fail template as for any other rule: from now on the rule stops CDK users too.

## The limits of the AWS API

`api/` has what aws/api-models-aws says about the input of every operation, at the commit in `extra.yaml`: the members, which of them are needed,
and their length, range, pattern and values. There is a file per service, named as its package in the AWS SDK for JavaScript. The tools check
inputs with it that no rule looks at, such as the calls of a custom resource in CDK. It is not a rule: nothing in it was tried one by one.

```jsonc
{"operations": {"PutParameter": 512},                        // where the input is in shapes; -1 takes nothing
"shapes": [
{"s":{"Name":513,"Value":515},"r":["Name","Value"]},        // s: a structure, r: what it needs
{"l":7,"max":50},                                           // l: a list of shape 7
{"m":[8,9]},                                                // m: a map, its key and its value
{"t":"string","min":1,"max":1024,"pattern":"^[a-z]+$"}      // t: a plain value. "any" is not checked
]}
```

- **min and max** count characters or items, or are the number itself.
- **pattern** has to be found in the value. Patterns that AWS matches against the whole value got `^` and `$` here.
- **enum** is the list of that day. AWS adds values, so one that is missing is not proof of an error.

Some limits in the models are not what AWS does. [api-wrong.yaml](api-wrong.yaml) names them, with the reason, and they are left out, or replaced
by the pattern that AWS itself names when it turns a value down. Two checks find them:

- `npm run api -- --update`, which makes the files again after changing the commit, tries every example input in the models (about 3,500).
- `test/api.test.ts` tries the values of all pass templates, which AWS has created.

Other limits are missing from the models, mostly for EC2, RDS, ElastiCache and other services with an old API. [api-more.yaml](api-more.yaml) adds
them. Each one was tried on AWS, so the schema of CloudFormation or a page of the documentation alone is not enough: some of those limits are not kept.
