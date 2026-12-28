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
