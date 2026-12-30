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

## Calls from Step Functions and EventBridge Scheduler

A state machine (`arn:aws:states:::aws-sdk:ssm:putParameter`) and a schedule (`arn:aws:scheduler:::aws-sdk:ssm:putParameter`) call the same APIs, so
`api/` holds for them too. They go through the AWS SDK for Java, which writes some names another way, and they check a call before it runs.
[integrations.json](integrations.json) has what follows neither from `api/` nor from the rule below:

| Key | What it is | Where it comes from |
|---|---|---|
| `services` | services whose name is not the file name without its hyphens | tried |
| `names` | arguments with a name of their own | tried |
| `types` | arguments that take text where the API says a number, or the reverse | tried |
| `unsupported` | APIs that cannot be called | [the documentation](https://docs.aws.amazon.com/step-functions/latest/dg/supported-services-awssdk.html), and AWS turned them down |
| `required` | arguments needed although the API can do without, such as a client token | tried |
| `optimized` | the services with an integration of their own (`arn:aws:states:::ecs:runTask`), and the arguments that it does not take | [the documentation](https://docs.aws.amazon.com/step-functions/latest/dg/integrate-optimized.html), and tried |
| `readOnly` | APIs that a schedule cannot call because they only read. Names such as `Get`, `Describe`, `List`, `Search` and `Validate` are not listed | tried |

**Names.** The first letter is a capital and the capitals after it become small, up to the one that starts the next word: `DBClusterIdentifier` is
`DbClusterIdentifier`, `kmsKeyId` is `KmsKeyId`, and `ResourceARN` stays. Words that Java has taken, such as `Default` and `Package`, get `Value` at the end.
`javaName` in `scripts/integrations.ts` does it. All arguments of the 19,301 APIs that Step Functions knew were compared with it on 2026-12-30.

**What is checked when.** This is what AWS did with 3,500 state machines and 2,000 schedules, each with one mistake:

| Mistake | State machine | Schedule |
|---|---|---|
| Missing argument, wrong type, wrong name, wrong case | turned down | turned down |
| Missing argument inside another one | created, the call fails | created, the call fails |
| Length, range, pattern, value that the API does not know | created, the call fails | created, the call fails |
| An object where text belongs | written as JSON | turned down |
| A name with `.$`, or any mistake in a value with `{% %}` | created, the call fails | |

`npm run integrations` checks the file without the network. `npm run integrations -- --measure` asks AWS for `required` again, and drops an API from
`unsupported` that AWS takes by now. It uses `ValidateStateMachineDefinition`, so it creates nothing and costs nothing.
