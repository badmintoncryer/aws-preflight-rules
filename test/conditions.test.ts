import * as fs from 'fs';
import * as os from 'os';
import * as path from 'path';
import { specializeTemplate, templateUnder, transformedResources, undecidedComparisons } from '../src/private/conditions';
import { PreflightEnforcePlugin } from '../src/private/enforce';
import { BUNDLED_RULES } from '../src/rules.generated';

const P = { P: { Type: 'String' } };
const C = { On: { 'Fn::Equals': [{ Ref: 'P' }, 'x'] }, Off: { 'Fn::Not': [{ Condition: 'On' }] } };

/** What the plugin reports for a template: `<rule> <severity>`. */
function report(template: object, region = 'us-east-1'): string[] {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'cdkpf-cond-'));
  const file = path.join(dir, 't.template.json');
  fs.writeFileSync(file, JSON.stringify(template));
  try {
    const st = { templatePath: file, stackConstructPath: 'S', region, accountId: '123456789012' };
    return new PreflightEnforcePlugin(BUNDLED_RULES, false).validate({ stackTemplates: [st] } as any).violations
      .map((v) => `${v.ruleName} ${v.severity}`);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

const nacl = (extra: object) => ({
  Type: 'AWS::EC2::NetworkAclEntry',
  Properties: { NetworkAclId: { Ref: 'Acl' }, RuleNumber: 100, Egress: false, Protocol: -1, RuleAction: 'allow', CidrBlock: '10.0.0.0/8' },
  ...extra,
});

const acl = { Acl: { Type: 'AWS::EC2::NetworkAcl', Properties: { VpcId: 'vpc-0123456789abcdef0' } } };

describe('conditions the defaults leave open', () => {
  test('two resources of which only one is ever created are not duplicates', () => {
    expect(report({ Parameters: P, Conditions: C, Resources: { ...acl, A: nacl({ Condition: 'On' }), B: nacl({ Condition: 'Off' }) } })).toEqual([]);
  });

  test('a duplicate that some deployment has is a warning, one that every deployment has is an error', () => {
    const some = report({ Parameters: P, Conditions: C, Resources: { ...acl, A: nacl({}), B: nacl({ Condition: 'On' }) } });
    expect(some.filter((s) => s.startsWith('pf-ec2-nacl-rule-number-unique'))).not.toEqual([]);
    expect(report({ Resources: { ...acl, A: nacl({}), B: nacl({}) } })).toContain('pf-ec2-nacl-rule-number-unique error');
  });

  test('a mistake in a conditional resource stays an error', () => {
    const q = { Type: 'AWS::EC2::NetworkAclEntry', Condition: 'On', Properties: { ...nacl({}).Properties } };
    const both = report({ Parameters: P, Conditions: C, Resources: { ...acl, A: q, B: { ...q } } });
    expect(both).toContain('pf-ec2-nacl-rule-number-unique error');
  });

  test('a finding that no branch has is not reported', () => {
    const vars = (v: object) => ({ Type: 'AWS::Lambda::Function', Properties: { Code: { ZipFile: 'exports.h = 1' }, Handler: 'index.h', Role: 'arn:aws:iam::123456789012:role/r', Runtime: 'nodejs22.x', Environment: { Variables: v } } });
    expect(report({ Parameters: P, Conditions: C, Resources: { F: vars({ 'Fn::If': ['On', { STAGE: 'a' }, { STAGE: 'b' }] }) } })).toEqual([]);
  });

  test('a mistake in every branch stays an error when the branches move its index', () => {
    const topic = (name: string, length: number) => ({ Name: name, Type: 'DENY', Definition: 'x'.repeat(length) });
    const none = { Ref: 'AWS::NoValue' };
    const topics = [{ 'Fn::If': ['On', topic('a', 9), none] }, { 'Fn::If': ['Off', topic('b', 9), none] }, topic('c', 201)];
    const guardrail = { Type: 'AWS::Bedrock::Guardrail', Properties: { Name: 'g', BlockedInputMessaging: 'i', BlockedOutputsMessaging: 'o', TopicPolicyConfig: { TopicsConfig: topics } } };
    expect(report({ Parameters: P, Conditions: C, Resources: { G: guardrail } })).toEqual(['pf-bedrock-guardrail-topic-definition-length error']);
  });

  test('IsProd and Not(IsProd) hang on one comparison', () => {
    const t = { Parameters: P, Conditions: C, Resources: { A: { Type: 'X', Condition: 'On' }, B: { Type: 'X', Condition: 'Off' } } };
    const atoms = undecidedComparisons(t);
    expect(atoms).toHaveLength(1);
    expect(Object.keys(templateUnder(t, {}, new Map([[atoms[0], true]])).Resources)).toEqual(['A']);
    expect(Object.keys(templateUnder(t, {}, new Map([[atoms[0], false]])).Resources)).toEqual(['B']);
  });
});

test('what Fn::Transform fills in is not claimed to be missing', () => {
  const inc = { 'Fn::Transform': { Name: 'AWS::Include', Parameters: { Location: 's3://b/k' } } };
  expect([...transformedResources({ Resources: { A: { Type: 'X', Properties: { P: { L: [1, inc] } } }, B: { Type: 'X' } } })]).toEqual(['A']);
  const doc = (d: object) => ({ Resources: { R: { Type: 'AWS::IAM::ManagedPolicy', Properties: { PolicyDocument: d } } } });
  expect(report(doc(inc)).filter((s) => s.endsWith(' error'))).toEqual([]);
  expect(report(doc({ Version: '2012-10-17' }))).toContain('pf-iam-policy-statement-required error');
});

test('AWS::Partition is the real one in the partitions the engine does not know', () => {
  const t = (arn: unknown) => ({ Resources: { R: { Type: 'AWS::IAM::Role', Properties: { ManagedPolicyArns: [arn] } } } });
  const sub = { 'Fn::Sub': 'arn:${AWS::Partition}:iam::aws:policy/ReadOnlyAccess' };
  expect(specializeTemplate(t(sub), { region: 'eusc-de-east-1' })).toEqual(t({ 'Fn::Sub': 'arn:aws-eusc:iam::aws:policy/ReadOnlyAccess' }));
  expect(specializeTemplate(t(sub), { region: 'us-east-1' })).toBeUndefined();
});

test('outputs of a nested stack and attributes of a custom resource are unknown values, each its own', () => {
  const t = (arn: unknown) => ({ Resources: { N: { Type: 'AWS::CloudFormation::Stack', Properties: { TemplateURL: 'https://s3.amazonaws.com/b/k' } }, Pw: { Type: 'Custom::Password', Properties: { ServiceToken: 'arn:aws:lambda:us-east-1:123456789012:function:f' } }, X: { Type: 'X', Properties: { V: arn } } } });
  const value = (v: unknown) => (specializeTemplate(t(v)) as any)?.Resources.X.Properties.V;
  expect(value({ 'Fn::GetAtt': ['N', 'Outputs.A'] })).toEqual({ 'Fn::ImportValue': 'N.Outputs.A' });
  expect(value({ 'Fn::GetAtt': 'Pw.Value' })).toEqual({ 'Fn::ImportValue': 'Pw.Value' });
  expect(value({ Ref: 'Pw' })).toEqual({ 'Fn::ImportValue': 'Pw' });
  expect(value({ Ref: 'N' })).toBeUndefined();
});

test('a parameter without a default has no value, whatever it allows', () => {
  const t = (p: object) => ({ Parameters: { P: p }, Resources: { X: { Type: 'X' } } });
  expect(specializeTemplate(t({ Type: 'String', AllowedValues: ['a', 'b'] }))).toEqual(t({ Type: 'String' }));
  expect(specializeTemplate(t({ Type: 'String', AllowedValues: ['a', 'b'], Default: 'b' }))).toBeUndefined();
});
