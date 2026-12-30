/**
 * How Step Functions and EventBridge Scheduler see the AWS API: model/integrations.json.
 *
 *   npm run integrations               checks the file against model/api. No network
 *   npm run integrations -- --measure  asks AWS again. It needs credentials with states:ValidateStateMachineDefinition,
 *                                      creates nothing, costs nothing and takes about ten minutes
 *
 * Measured: which arguments each API needs beyond those that the model names ("required"), and which of the APIs in "unsupported"
 * AWS takes by now. The rest of the file is written by hand; model/README.md says where it comes from.
 */
import { execFileSync } from 'child_process';
import * as fs from 'fs';
import * as path from 'path';
import type { ApiService } from './api';

const FILE = path.join(__dirname, '..', 'model', 'integrations.json');
const API = path.join(__dirname, '..', 'model', 'api');

export interface Integrations {
  measured: string;
  /** Services whose name is not the name of the file without its hyphens */
  services: Record<string, string>;
  /** Arguments whose name does not follow from the one in the API */
  names: Record<string, Record<string, string>>;
  /** Arguments that take another type than the API says, wherever they are in the input */
  types: Record<string, string[]>;
  /** APIs that cannot be called, because the documentation says so and AWS turned them down */
  unsupported: Record<string, string[]>;
  /** Arguments that the API can do without and Step Functions cannot, mostly because an SDK fills them in */
  required: Record<string, Record<string, string[]>>;
  /** arn:aws:states:::ecs:runTask and the like. without: arguments that they do not take, wherever they are in the input */
  optimized: Record<string, { api: string; operations: Record<string, { without?: string[]; required?: string[] }> }>;
  /** APIs that a schedule cannot call because they only read, and whose name does not show it */
  readOnly: string[];
}

/** Words that Java or its SDK has taken. An argument with this name gets Value at the end */
const TAKEN = ['boolean', 'default', 'double', 'enum', 'equals', 'float', 'int', 'interface', 'long', 'overrideconfiguration', 'package', 'public',
  'static', 'wait'];
/** The name in the AWS SDK for Java: DBClusterIdentifier is DbClusterIdentifier, SourceARN stays */
export function javaName(name: string): string {
  let i = 1;
  while (i < name.length && /[A-Z]/.test(name[i]) && !/[a-z]/.test(name[i + 1] ?? '')) i += 1;
  return `${name[0].toUpperCase()}${name.slice(1, i).toLowerCase()}${name.slice(i)}${TAKEN.includes(name.toLowerCase()) ? 'Value' : ''}`;
}
const camel = (s: string) => s[0].toLowerCase() + s.slice(1);

const models = new Map<string, ApiService>();
function model(service: string): ApiService {
  if (!models.has(service)) models.set(service, JSON.parse(fs.readFileSync(path.join(API, `${service}.json`), 'utf8')));
  return models.get(service)!;
}

/** Names in the file that model/api does not have */
export function strangers(data: Integrations): string[] {
  const out: string[] = [];
  const files = new Set(fs.readdirSync(API).map((f) => f.replace('.json', '')));
  const look = (at: string, service: string, operation?: string, members: string[] = [], anywhere = true) => {
    if (!files.has(service)) return void out.push(`${at}: no service ${service}`);
    const { operations, shapes } = model(service);
    if (operation && !(operation in operations)) return void out.push(`${at}: ${service} has no API ${operation}`);
    const known = new Set(operation && !anywhere ? Object.keys(shapes[operations[operation]]?.s ?? {}) : shapes.flatMap((s) => Object.keys(s.s ?? {})));
    out.push(...members.filter((m) => !known.has(m)).map((m) => `${at}: ${service} ${operation ?? ''} has no ${m}`));
  };
  for (const s of Object.values(data.services)) look('services', s);
  for (const [s, names] of Object.entries(data.names)) look('names', s, undefined, Object.keys(names));
  for (const [s, names] of Object.entries(data.types)) look('types', s, undefined, names);
  for (const [s, apis] of Object.entries(data.unsupported)) for (const o of apis) look('unsupported', s, o);
  for (const [s, apis] of Object.entries(data.required)) for (const [o, names] of Object.entries(apis)) look('required', s, o, names, false);
  for (const { api, operations } of Object.values(data.optimized)) {
    for (const [o, { without, required }] of Object.entries(operations)) {
      look('optimized', api, o, without);
      look('optimized', api, o, required, false);
    }
  }
  return out;
}

/** One line per service, so that a diff shows what changed */
export const print = (data: Integrations): string => `{\n${Object.entries(data).map(([k, v]) => {
  if (typeof v === 'string' || Array.isArray(v)) return `${JSON.stringify(k)}: ${JSON.stringify(v)}`;
  return `${JSON.stringify(k)}: {\n${Object.keys(v).sort().map((n) => `  ${JSON.stringify(n)}: ${JSON.stringify((v as any)[n])}`).join(',\n')}\n}`;
}).join(',\n')}\n}\n`;

type Answer = { missing: Set<string>; unknown: boolean };

/** What AWS says to a call of each API without arguments, 40 to a state machine */
async function ask(calls: [string, string][], arn: (service: string, api: string) => string): Promise<Map<string, Answer>> {
  const { SFNClient, ValidateStateMachineDefinitionCommand } = await import('@aws-sdk/client-sfn');
  const client = new SFNClient({ region: 'us-east-1', maxAttempts: 20, retryMode: 'adaptive' });
  const out = new Map<string, Answer>();
  const one = async (batch: [string, string][]): Promise<void> => {
    const states = Object.fromEntries(batch.map(([s, o], i) => [i, { Type: 'Task', Resource: arn(s, o), Parameters: {}, End: true }]));
    const { diagnostics, truncated } = await client.send(new ValidateStateMachineDefinitionCommand({
      definition: JSON.stringify({ StartAt: '0', States: states }), maxResults: 100, severity: 'ERROR',
    }));
    if (truncated && batch.length > 1) {
      await one(batch.slice(0, batch.length >> 1));
      return one(batch.slice(batch.length >> 1));
    }
    for (const [s, o] of batch) out.set(`${s}:${o}`, { missing: new Set(), unknown: false });
    for (const { location, message = '' } of diagnostics ?? []) {
      const at = batch[Number(location?.split('/')[2])];
      if (!at) continue; // two states without a way to them, and the like
      const answer = out.get(at.join(':'))!;
      if (message.includes('is not recognized')) answer.unknown = true;
      for (const m of message.matchAll(/The field '([^']+)' is required/g)) answer.missing.add(m[1]);
    }
  };
  const batches = Array.from({ length: Math.ceil(calls.length / 40) }, (_, i) => calls.slice(i * 40, i * 40 + 40));
  await Promise.all([0, 1, 2].map(async () => {
    for (let b = batches.pop(); b; b = batches.pop()) await one(b);
  }));
  return out;
}

async function measure(data: Integrations): Promise<Integrations> {
  const prefixes = new Map(Object.entries(data.services).map(([k, v]) => [v, k]));
  const files = fs.readdirSync(API).map((f) => f.replace('.json', '')).sort();
  const calls = files.flatMap((s) => Object.keys(model(s).operations).map((o): [string, string] => [s, o]));
  const answers = await ask(calls, (s, o) => `arn:aws:states:::aws-sdk:${prefixes.get(s) ?? s.replace(/-/g, '')}:${camel(o)}`);
  const known = [...answers.values()].filter((a) => !a.unknown).length;
  console.log(`${calls.length} APIs, ${known} of them known to Step Functions`);
  if (known < calls.length / 2) throw new Error('AWS knew fewer than half of the APIs. Nothing was written');

  const required: Integrations['required'] = {};
  for (const [service, operation] of calls) {
    const { missing } = answers.get(`${service}:${operation}`)!;
    const input = model(service).shapes[model(service).operations[operation]];
    const more = Object.keys(input?.s ?? {}).filter((m) => !input.r?.includes(m) && missing.has(data.names[service]?.[m] ?? javaName(m))).sort();
    if (more.length) (required[service] ??= {})[operation] = more;
  }
  const unsupported = Object.fromEntries(Object.entries(data.unsupported)
    .map(([s, apis]): [string, string[]] => [s, apis.filter((o) => answers.get(`${s}:${o}`)?.unknown)]).filter(([, apis]) => apis.length));
  return { ...data, measured: new Date().toISOString().slice(0, 10), unsupported, required };
}

async function main() {
  const text = fs.readFileSync(FILE, 'utf8');
  let data = JSON.parse(text) as Integrations;
  if (process.argv.includes('--measure')) {
    data = await measure(data);
    fs.writeFileSync(FILE, print(data));
    execFileSync('git', ['diff', '--stat', '--', FILE], { stdio: 'inherit' });
  } else if (print(data) !== text) {
    throw new Error('model/integrations.json is not laid out as scripts/integrations.ts writes it');
  }
  const wrong = strangers(data);
  if (wrong.length) throw new Error(`model/integrations.json has names that model/api does not have:\n${wrong.join('\n')}`);
  console.log(`model/integrations.json, measured on ${data.measured}: ok`);
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e instanceof Error ? e.message : e);
    process.exit(1);
  });
}
