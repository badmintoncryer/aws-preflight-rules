/** scripts/api.ts: the limits of the AWS API in short form */
import * as fs from 'fs';
import * as path from 'path';
import { addMore, type ApiService, breaks, convert, patternOf } from '../scripts/api';

const service = (name: string) => JSON.parse(fs.readFileSync(path.join(__dirname, '..', 'model', 'api', `${name}.json`), 'utf8')) as ApiService;

test('a model becomes operations and shapes', () => {
  const id = (n: string) => ({ target: `x#${n}` });
  const required = { 'smithy.api#required': {} };
  const { name, api } = convert({
    shapes: {
      'x#S': { type: 'service', traits: { 'aws.api#service': { sdkId: 'My Service' } } },
      'x#Make': { type: 'operation', input: id('MakeRequest') },
      'x#List': { type: 'operation', input: { target: 'smithy.api#Unit' } },
      'x#MakeRequest': {
        type: 'structure',
        members: {
          Name: { ...id('Name'), traits: required },
          Token: { target: 'smithy.api#String', traits: { ...required, 'smithy.api#idempotencyToken': {} } },
          Count: { target: 'smithy.api#Integer', traits: { 'smithy.api#range': { min: 1, max: 5 } } },
          Self: id('MakeRequest'),
        },
      },
      'x#Name': { type: 'string', traits: { 'smithy.api#length': { min: 1, max: 9 }, 'smithy.api#pattern': '[a-z]+' } },
    } as any,
  });
  expect(name).toBe('my-service');
  expect(api.operations.List).toBe(-1);
  const at = api.operations.Make;
  expect(api.shapes[at].r).toEqual(['Name']); // the SDK writes the token
  expect(api.shapes[api.shapes[at].s!.Self]).toBe(api.shapes[at]);
  expect(breaks(api, at, { Name: 'abc', Count: 5 })).toEqual([]);
  expect(breaks(api, at, { Name: 'a b', Count: 6, Other: 1 })).toEqual([
    '.Name: does not match ^(?:[a-z]+)$', '.Count: out of range', '.Other: not a member',
  ]);
});

test('a limit that the model lacks goes to one operation only', () => {
  // The two operations take the same structure
  const api: ApiService = { operations: { Make: 0, Change: 0 }, shapes: [{ s: { Names: 1, Name: 2 } }, { l: 2 }, { t: 'string' }] };
  addMore('x', api, { 'x:Make': [{ at: ['Names', 'Name'], max: 2, why: '' }], 'other:Make': [{ at: ['Nothing'], why: '' }] });
  expect(breaks(api, api.operations.Make, { Name: 'abc', Names: ['a', 'b', 'abc'] })).toEqual(['.Name: out of range', '.Names: 3 items']);
  expect(breaks(api, api.operations.Change, { Name: 'abc', Names: ['a', 'b', 'abc'] })).toEqual([]);
  expect(() => addMore('x', api, { 'x:Make': [{ at: ['Nope'], why: '' }] })).toThrow('x:Make has no Nope');
});

test('a pattern is for the whole value, unless it stands for a part', () => {
  expect(patternOf('[0-9a-zA-Z-_.]+')).toBe('^(?:[0-9a-zA-Z-_.]+)$');
  for (const part of ['\\S', '\\{####\\}', '^arn:', '^[a-z]+$']) expect(patternOf(part)).toBe(part);
  expect(new RegExp(patternOf('[\\u0020-\\uD7FF\\uD800\\uDBFF-\\uDC00\\uDFFF]*')!, 'su').test('\u{1F600}')).toBe(true);
  // Not for JavaScript, without an end there, escaped twice, with slashes around it
  for (const bad of ['^([a-z]+)*$', '\\p{Alnum}+', '\\\\+[1-9]\\\\d{1,14}$', '/^[a-z]+$/']) expect(patternOf(bad)).toBeUndefined();
  expect(patternOf('[^/\\\\\\p{Cc}]+')).toBeDefined(); // a backslash, and then \\p
});

// What AWS did with each of these on 2026-12-29
test.each([
  ['ssm', 'PutParameter', { Name: 'n', Type: 'String' }, '.Value: required'],
  ['ssm', 'PutParameter', { Name: 'n', Value: 'v', Description: 'a'.repeat(1025) }, '.Description: out of range'],
  ['ssm', 'PutParameter', { Name: 'n', Value: 'v', Type: 'string' }, '.Type: not one of the values'],
  ['ssm', 'PutParameter', { Name: 'n', Value: 'v', Tags: { a: 'b' } }, '.Tags: not a list'],
  ['ssm', 'PutParameter', { Name: 'n', Value: 'v', Type: 'String', Description: 'a'.repeat(1024) }, undefined],
  // From model/api-more.yaml
  ['ec2', 'CreateSecurityGroup', { GroupName: 'g', Description: "it's" }, '.Description: does not match'],
  ['ec2', 'CreateSecurityGroup', { GroupName: 'g', Description: 'a'.repeat(256) }, '.Description: out of range'],
  ['ec2', 'CreateSecurityGroup', { GroupName: 'g', Description: 'a. _-:/()#,@[]+=&;{}!$*' }, undefined],
  ['rds', 'CreateDBSubnetGroup', { DBSubnetGroupName: 'g', DBSubnetGroupDescription: '\u30c6\u30b9\u30c8', SubnetIds: ['s'] }, '.DBSubnetGroupDescription: does not match'],
  ['rds', 'CreateDBSubnetGroup', { DBSubnetGroupName: 'g', DBSubnetGroupDescription: "it's \u00e9", SubnetIds: ['s'] }, undefined],
  // From model/api-wrong.yaml
  ['cognito-identity-provider', 'CreateUserPoolClient', { UserPoolId: 'us-east-1_a', ClientName: 'app (dev)' }, undefined],
  ['cognito-identity-provider', 'CreateUserPoolClient', { UserPoolId: 'us-east-1_a', ClientName: 'app!' }, '.ClientName: does not match'],
  ['iam', 'CreatePolicy', { PolicyName: 'p', PolicyDocument: '{}', Description: 'a'.repeat(1001) }, '.Description: out of range'],
  ['iam', 'CreateRole', { RoleName: 'r', AssumeRolePolicyDocument: '{}', Description: 'a \u2014 b' }, '.Description: does not match'],
  ['lambda', 'CreateFunction', { FunctionName: 'f', Role: 'arn:aws:iam::123456789012:role/r', Code: {}, Handler: 'index .handler' }, '.Handler: does not match'],
])('%s %s', (name, operation, input, expected) => {
  const api = service(name);
  const found = breaks(api, api.operations[operation], input);
  if (expected) expect(found.join('\n')).toContain(expected);
  else expect(found).toEqual([]);
});

/**
 * AWS created everything in the pass templates. A limit that turns one of their values down is wrong: see model/api-wrong.yaml.
 * CloudFormation spells most settings as the API does, so the values are looked up by name.
 */
test('the limits take what was deployed', () => {
  const plain = (s: string) => s.toLowerCase().replace(/[^a-z0-9]/g, '');
  const files = fs.readdirSync(path.join(__dirname, '..', 'model', 'api')).map((f) => f.slice(0, -5));
  const other: Record<string, string> = {
    applicationautoscaling: 'application-auto-scaling', autoscaling: 'auto-scaling', bedrock: 'bedrock-agent', bedrockagentcore: 'bedrock-agentcore-control',
    cassandra: 'keyspaces', certificatemanager: 'acm', cognito: 'cognito-identity-provider', config: 'config-service', dms: 'database-migration-service',
    events: 'eventbridge', kinesisfirehose: 'firehose', logs: 'cloudwatch-logs', msk: 'kafka', opensearchservice: 'opensearch', ses: 'sesv2', stepfunctions: 'sfn',
  };
  const known = new Map<string, ApiService | undefined>();
  const api = (name: string) => {
    const file = other[name] ?? files.find((f) => plain(f) === name);
    if (!known.has(name)) known.set(name, file ? service(file) : undefined);
    return known.get(name);
  };
  let seen = 0;
  const wrong = new Set<string>();
  const walk = (a: ApiService, at: number, v: any, where: string) => {
    const s = a.shapes[at];
    if (v && typeof v === 'object' && !Array.isArray(v) && /^(Ref$|Fn::)/.test(Object.keys(v)[0] ?? '')) return;
    if (s.s && v && typeof v === 'object') {
      for (const [k, x] of Object.entries(v)) {
        const name = Object.keys(s.s).find((n) => plain(n) === plain(k));
        if (name) walk(a, s.s[name], x, `${where}.${name}`);
      }
    } else if (s.l !== undefined && Array.isArray(v)) {
      if (v.length < (s.min ?? 0) || v.length > (s.max ?? Infinity)) wrong.add(`${where}: ${v.length} items`);
      for (const x of v) walk(a, s.l, x, `${where}[]`);
    } else if ((s.t === 'string' || s.t === 'number') && typeof v === s.t && !s.enum && !String(v).startsWith('{{resolve')) {
      seen += 1;
      for (const b of breaks(a, at, v, where)) wrong.add(b);
    }
  };
  const rules = path.join(__dirname, '..', 'rules');
  for (const f of (fs.readdirSync(rules, { recursive: true }) as string[]).filter((x) => /[\\/]pass[^\\/]*\.template\.json$/.test(x))) {
    const { Resources } = JSON.parse(fs.readFileSync(path.join(rules, f), 'utf8')) as { Resources: Record<string, { Type: string; Properties?: object }> };
    for (const { Type, Properties } of Object.values(Resources)) {
      const [, svc, noun] = Type.split('::').map((x) => plain(x));
      const a = Type.startsWith('AWS::') ? api(svc) : undefined;
      const operation = a && ['create', 'put', 'register', 'request', 'run'].flatMap((verb) => Object.keys(a.operations).filter((o) => o.toLowerCase() === verb + noun))[0];
      if (operation && a.operations[operation] >= 0) walk(a, a.operations[operation], Properties, `${svc} ${operation}`);
    }
  }
  expect([...wrong]).toEqual([]);
  expect(seen).toBeGreaterThan(10_000);
});
