/**
 * Checks rules/ and packs it into one file for distribution, dist/rules.json.
 * It is the only file that cdk-preflight and tf-preflight read.
 */
import * as fs from 'fs';
import * as path from 'path';
import * as zlib from 'zlib';
import {
  type BundledLib, type BundledRule, collectLibs, collectRules, defaultsProblems, DEFAULTS_MODULE, nameCollisions, readDefaults,
} from './bundle-rules';

export const ROOT = path.join(__dirname, '..');

export interface RuleBundle {
  /** Raised only when the format changes and older readers can no longer read it. */
  readonly schemaVersion: 1;
  readonly version: string;
  /** Shared modules (rules/_lib) that are loaded before all rules. */
  readonly libs: BundledLib[];
  /** Rules of the service "terraform" read Terraform types (aws_*) directly. The CDK side skips them. */
  readonly rules: BundledRule[];
}

export function bundle(root: string = ROOT): RuleBundle {
  const rules = collectRules(root);
  const libs = collectLibs(root);
  const collisions = nameCollisions([...rules.map((r) => ({ name: r.id, rego: r.rego })), ...libs]);
  if (collisions.length > 0) throw new Error(`rego name collisions:\n  ${collisions.join('\n  ')}`);
  const undeclared = defaultsProblems(readDefaults(root), [
    ...rules.map((r) => ({ owner: r.id, rego: r.rego })),
    ...libs.filter((l) => l.name !== DEFAULTS_MODULE).map((l) => ({ owner: l.name, rego: l.rego })),
  ]);
  if (undeclared.length > 0) throw new Error(`rules/_defaults.yaml:\n  ${undeclared.join('\n  ')}`);
  for (const r of rules) {
    const native = r.resourceTypes.every((t) => t.startsWith('aws_'));
    if (native !== (r.service === 'terraform')) throw new Error(`${r.id}: rules that read aws_* types, and only those, belong in rules/terraform`);
    if (!r.id.startsWith(native ? 'tf-' : 'pf-')) throw new Error(`${r.id}: ids start with tf- in rules/terraform and pf- elsewhere`);
  }
  const { version } = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8')) as { version: string };
  return { schemaVersion: 1, version, libs, rules };
}

if (require.main === module) {
  const b = bundle();
  const json = JSON.stringify(b);
  fs.mkdirSync(path.join(ROOT, 'dist'), { recursive: true });
  fs.writeFileSync(path.join(ROOT, 'dist', 'rules.json'), json);
  const kb = (n: number) => `${Math.round(n / 1024)} KB`;
  console.log(`${b.rules.length} rules, ${b.libs.length} helper modules -> dist/rules.json (${kb(json.length)}, ${kb(zlib.gzipSync(json).length)} gzipped)`);
}
