/**
 * The limits in the AWS API: which inputs an operation takes, which it needs, and their length, range, form and values.
 *
 *   npm run api                 checks model/api. No network
 *   npm run api -- --update     makes model/api from aws/api-models-aws at the commit in model/extra.yaml
 *                               (MODELS=<a checkout> reads it from disk), without the limits in model/api-wrong.yaml
 *                               and with those in model/api-more.yaml
 *
 * One file per service, named as its package in the AWS SDK for JavaScript (@aws-sdk/client-<name>).
 */
import { execFileSync } from 'child_process';
import * as fs from 'fs';
import * as os from 'os';
import * as path from 'path';
import * as vm from 'vm';
import * as YAML from 'yaml';

const ROOT = path.join(__dirname, '..');

/** A shape. The names are short because there are about 100,000 of them */
export interface ApiShape {
  /** A structure: its members, as places in the list of shapes */
  s?: Record<string, number>;
  /** What the structure needs */
  r?: string[];
  /** A list of this */
  l?: number;
  /** A map: the key and the value */
  m?: [number, number];
  /** A plain value: string, number, boolean, or any where nothing is checked */
  t?: 'string' | 'number' | 'boolean' | 'any';
  /** The least and the most: characters, items or the number itself */
  min?: number;
  max?: number;
  /** Has to be found somewhere in the value. What has to match the whole value says so with ^ and $ */
  pattern?: string;
  enum?: string[];
}
export interface ApiService {
  /** The input of each operation, as a place in the list. -1 takes nothing */
  operations: Record<string, number>;
  shapes: ApiShape[];
}

interface Member { target: string; traits?: Record<string, any> }
interface Smithy {
  type: string;
  members?: Record<string, Member>;
  member?: Member;
  key?: Member;
  value?: Member;
  input?: { target: string };
  traits?: Record<string, any>;
}

const PLAIN: Record<string, ApiShape['t']> = {
  string: 'string', enum: 'string',
  byte: 'number', short: 'number', integer: 'number', long: 'number', float: 'number', double: 'number', intenum: 'number',
  boolean: 'boolean',
};

const PROBES = ['a', 'A', '0', 'a-', 'a.', 'a/', 'a:', '-', ' ', 'a ', '_', 'a,', 'a+', '1.', 'a1']
  .flatMap((c) => [28, 2000].map((n) => `${c.repeat(n).slice(0, n)}\u0001`));
/** JavaScript goes back and tries again, so a pattern such as ^([a-z]+)*$ may not end on a long value that does not match */
function endless(re: RegExp): boolean {
  try {
    vm.runInNewContext('for (const p of probes) re.test(p)', { re, probes: PROBES }, { timeout: 600 });
    return false;
  } catch {
    return true;
  }
}

/**
 * AWS matches most patterns against the whole value, although they have no ^ and $: "my group" is turned down for [0-9a-zA-Z-_.]+.
 * A pattern without a repeat, such as \S or \{####\}, stands for something that has to be in the value,
 * and so does one with only one end marked, such as ^arn:. The examples in the models show it (see problemsInExamples).
 * Left out: a pattern that JavaScript cannot read or that takes it too long, and one that was escaped twice (\\d for \d) or written with slashes around it.
 * Those turn down what AWS takes.
 */
export function patternOf(p: string): string | undefined {
  if (/^\/\^.*\$\/$/s.test(p) || [...p.matchAll(/\\(.)(.?)/gsu)].some(([, c, next]) => c === '\\' && /[pPdDsSwW+]/.test(next))) return undefined;
  // Characters beyond U+FFFF, with the middle two halves the wrong way round. JavaScript would turn an emoji down
  p = p.replace(/\\uD800\\uDBFF-\\uDC00\\uDFFF/gi, '\\uD800\\uDC00-\\uDBFF\\uDFFF');
  const out = /^\^|\$$/.test(p) || !/[*+{]/.test(p.replace(/\\./g, '')) ? p : `^(?:${p})$`;
  try {
    return endless(new RegExp(out, 'su')) ? undefined : out;
  } catch {
    return undefined;
  }
}

/** Which limits of which shapes are wrong (model/api-wrong.yaml) */
type Wrong = Record<string, { drop?: ('min' | 'max' | 'pattern')[]; pattern?: string; why: string }>;

/** Turns the model of one service into the short form. Returns the name of its package too */
export function convert(model: { shapes: Record<string, Smithy> }, wrong: Wrong = {}): { name: string; api: ApiService } {
  const all = model.shapes;
  const service = Object.values(all).find((s) => s.type === 'service');
  const name = String(service?.traits?.['aws.api#service']?.sdkId ?? '').toLowerCase().replace(/ /g, '-');
  if (!name) throw new Error('no service with an sdkId');
  const shapes: ApiShape[] = [];
  const place = new Map<string, number>();

  // A member may carry limits of its own, on top of those of its shape
  const add = (m: Member): number => {
    const { 'smithy.api#length': length, 'smithy.api#range': range, 'smithy.api#pattern': pattern } = m.traits ?? {};
    const own = length || range || pattern ? JSON.stringify([length, range, pattern]) : '';
    const id = `${m.target}|${own}`;
    const known = place.get(id);
    if (known !== undefined) return known;
    const at = shapes.push({}) - 1;
    place.set(id, at);
    const s = all[m.target];
    const traits = { ...s?.traits, ...m.traits };
    const out = shapes[at];
    if (s?.type === 'structure' || s?.type === 'union') {
      out.s = {};
      for (const [k, x] of Object.entries(s.members ?? {})) out.s[k] = add(x);
      // The SDK writes an idempotency token when there is none
      const needs = Object.entries(s.members ?? {}).filter(([, x]) => x.traits?.['smithy.api#required'] && !x.traits['smithy.api#idempotencyToken']).map(([k]) => k);
      if (needs.length > 0) out.r = needs;
    } else if (s?.type === 'list' || s?.type === 'set') {
      out.l = add(s.member!);
    } else if (s?.type === 'map') {
      out.m = [add(s.key!), add(s.value!)];
    } else {
      out.t = PLAIN[(s?.type ?? m.target.replace(/^smithy\.api#(Primitive)?/, '')).toLowerCase()] ?? 'any';
      if (out.t === 'any') return at;
      const values = s?.type === 'enum'
        ? Object.entries(s.members ?? {}).map(([k, x]) => String(x.traits?.['smithy.api#enumValue'] ?? k))
        : (traits['smithy.api#enum'] as { value: string }[] | undefined)?.map((x) => x.value);
      if (values) out.enum = values;
      const pattern = traits['smithy.api#pattern'] && patternOf(traits['smithy.api#pattern']);
      if (pattern) out.pattern = pattern;
    }
    const { min, max } = traits['smithy.api#length'] ?? traits['smithy.api#range'] ?? {};
    if (min !== undefined) out.min = Number(min);
    if (max !== undefined) out.max = Number(max);
    const fix = wrong[`${name}#${m.target.split('#')[1]}`];
    for (const limit of fix?.drop ?? []) delete out[limit];
    if (fix?.pattern) out.pattern = fix.pattern;
    return at;
  };

  const operations: ApiService['operations'] = {};
  for (const [id, s] of Object.entries(all).sort(([a], [b]) => (a < b ? -1 : 1))) {
    if (s.type !== 'operation') continue;
    const input = s.input?.target;
    operations[id.split('#')[1]] = !input || input === 'smithy.api#Unit' ? -1 : add({ target: input });
  }
  return { name, api: { operations, shapes } };
}

/** service:Operation -> limits that AWS keeps to and its model does not say (model/api-more.yaml) */
export type More = Record<string, { at: string[]; min?: number; max?: number; pattern?: string; why: string }[]>;

/** Adds them. Each place gets shapes of its own, since other operations and members use the same ones */
export function addMore(name: string, a: ApiService, more: More): void {
  const copied = new Set<number>();
  const own = (i: number): number => {
    if (copied.has(i)) return i;
    const at = a.shapes.push({ ...a.shapes[i], ...(a.shapes[i].s && { s: { ...a.shapes[i].s } }) }) - 1;
    copied.add(at);
    return at;
  };
  for (const [key, limits] of Object.entries(more)) {
    const [service, operation] = key.split(':');
    if (service !== name) continue;
    if (!(a.operations[operation] >= 0)) throw new Error(`api-more.yaml: no operation ${key}`);
    a.operations[operation] = own(a.operations[operation]);
    for (const { at, min, max, pattern } of limits) {
      for (const member of at) {
        let here = a.shapes[a.operations[operation]];
        for (const n of member.split('.')) {
          for (; here.l !== undefined; here = a.shapes[here.l]) here.l = own(here.l);
          if (here.s?.[n] === undefined) throw new Error(`api-more.yaml: ${key} has no ${member}`);
          here.s[n] = own(here.s[n]);
          here = a.shapes[here.s[n]];
        }
        Object.assign(here, { ...(min !== undefined && { min }), ...(max !== undefined && { max }), ...(pattern && { pattern }) });
      }
    }
  }
}

/** What an input breaks. Names the kind of limit and the place */
export function breaks(a: ApiService, at: number, v: any, where = ''): string[] {
  const s = a.shapes[at];
  const outside = (n: number) => n < (s.min ?? -Infinity) || n > (s.max ?? Infinity);
  if (v === null || v === undefined) return [];
  if (s.s) {
    if (typeof v !== 'object' || Array.isArray(v)) return [`${where}: not an object`];
    return [
      ...Object.entries(v).flatMap(([k, x]) => (k in s.s! ? breaks(a, s.s![k], x, `${where}.${k}`) : [`${where}.${k}: not a member`])),
      ...(s.r ?? []).filter((r) => !(r in v)).map((r) => `${where}.${r}: required`),
    ];
  }
  if (s.l !== undefined) {
    if (!Array.isArray(v)) return [`${where}: not a list`];
    return [...(outside(v.length) ? [`${where}: ${v.length} items`] : []), ...v.flatMap((x) => breaks(a, s.l!, x, `${where}[]`))];
  }
  if (s.m) return Object.entries(v).flatMap(([k, x]) => [...breaks(a, s.m![0], k, `${where}{}`), ...breaks(a, s.m![1], x, `${where}{}`)]);
  if (s.t === 'any') return [];
  if (typeof v !== s.t) return [`${where}: not a ${s.t}`];
  if (s.enum) return s.enum.includes(v) ? [] : [`${where}: not one of the values`];
  if (outside(s.t === 'string' ? [...v].length : v)) return [`${where}: out of range`];
  return s.pattern && !new RegExp(s.pattern, 'su').test(v) ? [`${where}: does not match ${s.pattern}`] : [];
}

/** The models carry inputs that work. A limit that turns one of them down was read wrong */
function problemsInExamples(model: { shapes: Record<string, Smithy> }, a: ApiService): string[] {
  return Object.entries(model.shapes).filter(([, s]) => s.type === 'operation').flatMap(([id, s]) => {
    const name = id.split('#')[1];
    const examples = (s.traits?.['smithy.api#examples'] ?? []) as { input?: object; error?: object }[];
    return a.operations[name] < 0 ? [] : examples.filter((e) => !e.error).flatMap((e) => breaks(a, a.operations[name], e.input).map((b) => name + b));
  });
}

/** One shape on a line, so that a diff shows what AWS changed */
export const print = (a: ApiService): string =>
  `{"operations":${JSON.stringify(a.operations)},\n"shapes":[\n${a.shapes.map((s) => JSON.stringify(s)).join(',\n')}\n]}\n`;

/** Places that lead nowhere */
export function broken(a: ApiService): string[] {
  const bad = (i: number) => !Number.isInteger(i) || i < 0 || i >= a.shapes.length;
  return [
    ...Object.entries(a.operations).filter(([, i]) => i !== -1 && bad(i)).map(([o]) => o),
    ...a.shapes.flatMap((s, i) => [...Object.values(s.s ?? {}), ...(s.l === undefined ? [] : [s.l]), ...(s.m ?? [])].some(bad) ? [`shape ${i}`] : []),
    ...a.shapes.flatMap((s, i) => (s.r ?? []).some((r) => !(r in (s.s ?? {}))) ? [`shape ${i} needs what it does not have`] : []),
  ];
}

const DIR = path.join(ROOT, 'model', 'api');

function checkout(): string {
  if (process.env.MODELS) return process.env.MODELS;
  const { commit } = YAML.parse(fs.readFileSync(path.join(ROOT, 'model', 'extra.yaml'), 'utf8')) as { commit: string };
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'api-models-'));
  const git = (...a: string[]) => execFileSync('git', ['-C', dir, ...a], { stdio: ['ignore', 'ignore', 'inherit'] });
  git('init', '-q');
  git('fetch', '-q', '--depth', '1', 'https://github.com/aws/api-models-aws.git', commit);
  git('checkout', '-q', 'FETCH_HEAD');
  return dir;
}

function update(): void {
  const wrong = YAML.parse(fs.readFileSync(path.join(ROOT, 'model', 'api-wrong.yaml'), 'utf8')) as Wrong;
  const more = YAML.parse(fs.readFileSync(path.join(ROOT, 'model', 'api-more.yaml'), 'utf8')) as More;
  const left = new Set(Object.keys(more).map((k) => k.split(':')[0]));
  const from = path.join(checkout(), 'models');
  fs.rmSync(DIR, { recursive: true, force: true });
  fs.mkdirSync(DIR, { recursive: true });
  for (const s of fs.readdirSync(from).sort()) {
    const versions = path.join(from, s, 'service');
    const newest = fs.readdirSync(versions).sort().pop()!;
    const file = fs.readdirSync(path.join(versions, newest)).find((f) => f.endsWith('.json'))!;
    const model = JSON.parse(fs.readFileSync(path.join(versions, newest, file), 'utf8')) as { shapes: Record<string, Smithy> };
    const { name, api } = convert(model, wrong);
    addMore(name, api, more);
    left.delete(name);
    const problems = problemsInExamples(model, api);
    if (problems.length > 0) throw new Error(`${name}: the limits turn down an example of AWS\n  ${problems.join('\n  ')}`);
    const to = path.join(DIR, `${name}.json`);
    if (fs.existsSync(to)) throw new Error(`${s}: there is a ${name} already`);
    fs.writeFileSync(to, print(api));
  }
  if (left.size > 0) throw new Error(`api-more.yaml: no service ${[...left].join(', ')}`);
}

function main(): void {
  if (process.argv.includes('--update')) update();
  let operations = 0;
  const problems: string[] = [];
  const files = fs.readdirSync(DIR);
  for (const f of files) {
    const a = JSON.parse(fs.readFileSync(path.join(DIR, f), 'utf8')) as ApiService;
    operations += Object.keys(a.operations).length;
    problems.push(...broken(a).map((p) => `${f}: ${p}`));
  }
  for (const p of problems) console.error(p);
  console.log(`${files.length} services, ${operations} operations: ${problems.length} problems`);
  if (problems.length > 0) process.exitCode = 1;
}
if (require.main === module) main();
