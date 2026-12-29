/** scripts/api.ts: the limits of the AWS API in short form */
import * as fs from 'fs';
import * as path from 'path';
import { type ApiService, breaks, convert, patternOf } from '../scripts/api';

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

test('a pattern is for the whole value, unless it stands for a part', () => {
  expect(patternOf('[0-9a-zA-Z-_.]+')).toBe('^(?:[0-9a-zA-Z-_.]+)$');
  for (const part of ['\\S', '\\{####\\}', '^arn:', '^[a-z]+$']) expect(patternOf(part)).toBe(part);
  expect(patternOf('\\p{Alnum}+')).toBeUndefined();
});

// What AWS did with each of these on 2026-12-29
test.each([
  ['ssm', 'PutParameter', { Name: 'n', Type: 'String' }, '.Value: required'],
  ['ssm', 'PutParameter', { Name: 'n', Value: 'v', Description: 'a'.repeat(1025) }, '.Description: out of range'],
  ['ssm', 'PutParameter', { Name: 'n', Value: 'v', Type: 'string' }, '.Type: not one of the values'],
  ['ssm', 'PutParameter', { Name: 'n', Value: 'v', Tags: { a: 'b' } }, '.Tags: not a list'],
  ['ssm', 'PutParameter', { Name: 'n', Value: 'v', Type: 'String', Description: 'a'.repeat(1024) }, undefined],
  ['iam', 'CreatePolicy', { PolicyName: 'p', PolicyDocument: '{}', Description: 'a'.repeat(1001) }, '.Description: out of range'],
  ['iam', 'CreateRole', { RoleName: 'r', AssumeRolePolicyDocument: '{}', Description: 'a \u2014 b' }, '.Description: does not match'],
  ['lambda', 'CreateFunction', { FunctionName: 'f', Role: 'arn:aws:iam::123456789012:role/r', Code: {}, Handler: 'index .handler' }, '.Handler: does not match'],
])('%s %s', (name, operation, input, expected) => {
  const api = service(name);
  const found = breaks(api, api.operations[operation], input);
  if (expected) expect(found.join('\n')).toContain(expected);
  else expect(found).toEqual([]);
});
