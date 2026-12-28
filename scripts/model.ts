/**
 * The names that CloudFormation does not have (model/extra.yaml).
 *
 *   npm run model               checks extra.json, the rules and the templates against CloudFormation. No network
 *   npm run model -- --update   looks the names up in aws/api-models-aws and writes extra.json
 *                               (MODELS=<a checkout> reads them from disk)
 */
import * as fs from 'fs';
import * as path from 'path';
import { loadAwsServiceSpecSync } from '@aws-cdk/aws-service-spec';
import * as YAML from 'yaml';
import { bundle, ROOT } from './bundle';
import type { BundledRule } from './bundle-rules';

/** A kind of value. The same form that terraform-provider-preflight uses for the CloudFormation schema */
export interface Kind {
  readonly k: string;
  readonly el?: Kind;
  readonly props?: Record<string, Kind>;
}
export interface ExtraType {
  /** CloudFormation has the type, and only these settings are missing */
  readonly cfn: boolean;
  readonly props: Record<string, Kind>;
}
export interface Extra {
  /** The text of extra.yaml that this was made from */
  readonly source: string;
  readonly types: Record<string, ExtraType>;
}
type Entry = string | Record<string, string>;
interface Shape {
  type: string;
  members?: Record<string, { target: string; traits?: Record<string, unknown> }>;
  member?: { target: string };
  value?: { target: string };
}

const pascal = (s: string) => s[0].toUpperCase() + s.slice(1);

/** What extra.yaml says, without comments, so that only a real change asks for an update */
export function readSource(root: string): { text: string; commit: string; services: Record<string, string>; types: Record<string, Entry> } {
  const y = YAML.parse(fs.readFileSync(path.join(root, 'model', 'extra.yaml'), 'utf8')) as {
    commit: string; services: Record<string, string>; types: Record<string, Entry>;
  };
  return { ...y, text: JSON.stringify(y) };
}
export const readExtra = (root: string): Extra => JSON.parse(fs.readFileSync(path.join(root, 'model', 'extra.json'), 'utf8')) as Extra;

/** Turns a shape into a kind. A shape inside itself ends as "rec" */
function kindOf(shapes: Record<string, Shape>, id: string, seen: readonly string[] = []): Kind {
  const s = shapes[id];
  if (!s) {
    const simple = id.replace(/^smithy\.api#(Primitive)?/, '').toLowerCase();
    return { k: ({ long: 'integer', double: 'number', float: 'number', timestamp: 'date-time', document: 'json' } as Record<string, string>)[simple] ?? simple };
  }
  if (seen.includes(id)) return { k: 'rec' };
  const next = [...seen, id];
  switch (s.type) {
    case 'structure':
    case 'union':
      return { k: 'obj', props: Object.fromEntries(Object.entries(s.members ?? {}).map(([n, m]) => [pascal(n), kindOf(shapes, m.target, next)])) };
    case 'list':
    case 'set':
      return { k: 'list', el: kindOf(shapes, s.member!.target, next) };
    case 'map':
      return { k: 'map', el: kindOf(shapes, s.value!.target, next) };
    case 'enum': return { k: 'string' };
    case 'intEnum':
    case 'long': return { k: 'integer' };
    case 'double':
    case 'float': return { k: 'number' };
    case 'timestamp': return { k: 'date-time' };
    case 'document': return { k: 'json' };
    default: return { k: s.type };
  }
}

/** Finds service#Shape, service#Shape$Member or service#Shape$Member[Key] */
export function lookUp(models: Record<string, Record<string, Shape>>, ref: string): Kind {
  const m = /^([a-z0-9-]+)#(\w+)(?:\$(\w+)(?:\[(\w+)\])?)?$/.exec(ref);
  if (!m) throw new Error(`${ref}: write service#Shape, service#Shape$Member or service#Shape$Member[Key]`);
  const [, service, shape, member, key] = m;
  const shapes = models[service];
  if (!shapes) throw new Error(`${ref}: ${service} is not under services`);
  const id = Object.keys(shapes).find((x) => x.endsWith(`#${shape}`));
  if (!id) throw new Error(`${ref}: the API model has no shape ${shape}`);
  if (!member) return kindOf(shapes, id);
  const found = shapes[id].members?.[member];
  if (!found) throw new Error(`${ref}: ${shape} has no member ${member}`);
  if (!key) return kindOf(shapes, found.target);
  const doc = String(found.traits?.['smithy.api#documentation'] ?? '');
  if (!new RegExp(`<code>${key}</code>`).test(doc)) throw new Error(`${ref}: the documentation of ${member} does not name ${key}`);
  return { k: 'string' };
}

/** CloudFormation: type -> settings at the top */
export function cloudFormation(): Map<string, Set<string>> {
  const db = loadAwsServiceSpecSync();
  return new Map(db.all('resource').map((r) => [r.cloudFormationType, new Set(Object.keys(r.properties))]));
}

export function resolve(source: ReturnType<typeof readSource>, models: Record<string, Record<string, Shape>>, cfn: Map<string, Set<string>>): Extra {
  const types: Record<string, ExtraType> = {};
  for (const [type, entry] of Object.entries(source.types)) {
    if (!/^AWS::\w+::\w+$/.test(type)) throw new Error(`${type}: write AWS::Service::Name`);
    const { '*': whole, ...some } = typeof entry === 'string' ? { '*': entry } : entry;
    const all = whole ? lookUp(models, whole) : undefined;
    if (all && all.k !== 'obj') throw new Error(`${type}: ${whole} is not a structure`);
    const props = { ...all?.props };
    for (const [name, ref] of Object.entries(some)) props[name] = lookUp(models, ref);
    types[type] = { cfn: cfn.has(type), props };
  }
  return { source: source.text, types };
}

/** Names that CloudFormation has as well by now */
export function caughtUp(extra: Extra, cfn: Map<string, Set<string>>): string[] {
  return Object.entries(extra.types).flatMap(([type, t]) => {
    const have = cfn.get(type);
    if (!have) return [];
    if (!t.cfn) return [`${type}: CloudFormation has this type now`];
    return Object.keys(t.props).filter((p) => have.has(p)).map((p) => `${type}.${p}: CloudFormation has this setting now`);
  });
}

/** Types and settings in the rules and templates that are in neither place. Of the types that CloudFormation has, only the settings at the top */
export function unknownNames(
  rules: readonly BundledRule[], extra: Extra, cfn: Map<string, Set<string>>, templates: (r: BundledRule) => Record<string, unknown>[],
): string[] {
  const out = new Set<string>();
  for (const r of rules.filter((x) => x.service !== 'terraform')) {
    const mine = r.resourceTypes.filter((t) => extra.types[t]);
    for (const t of r.resourceTypes) {
      if (t.startsWith('AWS::') && !cfn.has(t) && !extra.types[t] && !t.startsWith('AWS::CloudFormation::')) out.add(`${r.id}: ${t} is in neither CloudFormation nor model/extra.yaml`);
    }
    if (mine.length === 0) continue;
    for (const doc of templates(r)) {
      const resources = (doc.Resources ?? {}) as Record<string, { Type: string; Properties?: Record<string, unknown> }>;
      for (const { Type, Properties } of Object.values(resources)) {
        if (!mine.includes(Type)) continue;
        for (const p of Object.keys(Properties ?? {})) {
          if (!extra.types[Type].props[p] && !cfn.get(Type)?.has(p)) out.add(`${r.id}: ${Type}.${p} is in neither CloudFormation nor model/extra.yaml`);
        }
      }
    }
  }
  return [...out].sort();
}

async function load(source: ReturnType<typeof readSource>): Promise<Record<string, Record<string, Shape>>> {
  const read = async (file: string) => {
    if (process.env.MODELS) return fs.readFileSync(path.join(process.env.MODELS, 'models', file), 'utf8');
    const r = await fetch(`https://raw.githubusercontent.com/aws/api-models-aws/${source.commit}/models/${file}`);
    if (!r.ok) throw new Error(`${file}: ${r.status}`);
    return r.text();
  };
  const all = Object.entries(source.services).map(async ([s, f]) => [s, (JSON.parse(await read(f)) as { shapes: Record<string, Shape> }).shapes] as const);
  return Object.fromEntries(await Promise.all(all));
}

async function main(): Promise<void> {
  const source = readSource(ROOT);
  const cfn = cloudFormation();
  const file = path.join(ROOT, 'model', 'extra.json');
  if (process.argv.includes('--update')) {
    fs.writeFileSync(file, `${JSON.stringify(resolve(source, await load(source), cfn), null, 1)}\n`);
  }
  const extra = readExtra(ROOT);
  const problems = extra.source === source.text ? [] : ['model/extra.json is out of date; run npm run model -- --update'];
  problems.push(...caughtUp(extra, cfn));
  problems.push(...unknownNames(bundle().rules, extra, cfn, (r) => {
    const dir = path.join(ROOT, 'rules', r.service, r.id, 'templates');
    return fs.readdirSync(dir).filter((f) => f.endsWith('.template.json')).map((f) => JSON.parse(fs.readFileSync(path.join(dir, f), 'utf8')) as Record<string, unknown>);
  }));
  for (const p of problems) console.error(p);
  console.log(`${Object.keys(extra.types).length} types with names that CloudFormation does not have: ${problems.length} problems`);
  if (problems.length > 0) process.exitCode = 1;
}
if (require.main === module) void main();
