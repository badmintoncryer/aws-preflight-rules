/** scripts/integrations.ts: how Step Functions and EventBridge Scheduler see the AWS API */
import * as fs from 'fs';
import * as path from 'path';
import { type Integrations, javaName, print, strangers } from '../scripts/integrations';

const data = JSON.parse(fs.readFileSync(path.join(__dirname, '..', 'model', 'integrations.json'), 'utf8')) as Integrations;

// AWS took each of these on 2026-12-30
test.each([
  ['Name', 'Name'], ['kmsKeyId', 'KmsKeyId'], ['DBClusterIdentifier', 'DbClusterIdentifier'], ['DBName', 'DbName'], ['ResourceARN', 'ResourceARN'],
  ['BOOL', 'Bool'], ['S', 'S'], ['SS', 'Ss'], ['IAMUser', 'IamUser'], ['VPCId', 'VpcId'], ['package', 'PackageValue'], ['Default', 'DefaultValue'],
])('%s is %s', (name, java) => expect(javaName(name)).toBe(java));

test('the names are those of the API', () => {
  expect(strangers(data)).toEqual([]);
  expect(strangers({
    ...data, services: { x: 'nope' }, unsupported: { ssm: ['Nope'] }, required: { ssm: { PutParameter: ['Key'] } }, types: { ssm: ['Nope'] },
  })).toEqual([
    'services: no service nope', 'types: ssm  has no Nope', 'unsupported: ssm has no API Nope', 'required: ssm PutParameter has no Key',
  ]);
});

test('the layout stays as it is written', () => expect(JSON.parse(print(data))).toEqual(data));
