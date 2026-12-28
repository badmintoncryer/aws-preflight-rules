/**
 * Checks rules/ and packs it into one file for distribution, dist/rules.json.
 * It is the only file that cdk-preflight and tf-preflight read.
 * cdk-preflight runs this script with its own packages, so it may import nothing but yaml.
 */
import * as fs from 'fs';
import * as path from 'path';
import * as zlib from 'zlib';
import {
  type BundledLib, type BundledRule, collectLibs, collectRules, defaultsProblems, DEFAULTS_MODULE, nameCollisions, readDefaults,
} from './bundle-rules';
import type { Extra } from './model';
import { type RejectedBy, readRejectedBy } from './rejected-by';

export const ROOT = path.join(__dirname, '..');

/** Moved out of rules/terraform after a release. People may have the id in an ignore comment, so it stays */
const KEPT_IDS = new Set(['tf-s3-object-tag-limit']);

export interface PackedRule extends BundledRule {
  /** Who rejects it, when that is not the AWS service itself. The other tool leaves the rule out. */
  readonly rejectedBy?: RejectedBy;
  /** false when it takes a type or a property that CloudFormation does not have (model/extra.yaml), so the CDK side has nothing to look at. */
  readonly cfn?: false;
}

export interface RuleBundle {
  /** Raised only when the format changes and older readers can no longer read it. */
  readonly schemaVersion: 1;
  readonly version: string;
  /** Shared modules (rules/_lib) that are loaded before all rules. */
  readonly libs: BundledLib[];
  /** Rules of the service "terraform" read Terraform types (aws_*) directly. The CDK side skips them. */
  readonly rules: PackedRule[];
  /** The names in the rules that CloudFormation does not have (model/extra.yaml), with their kinds. */
  readonly extra: Extra['types'];
}

/** The fail template is what the rule is about. A rule that also works without the extra name has one without it */
function failsOnExtraName(root: string, r: BundledRule, extra: Extra['types']): boolean {
  const file = path.join(root, 'rules', r.service, r.id, 'templates', 'fail.template.json');
  const { Resources } = JSON.parse(fs.readFileSync(file, 'utf8')) as { Resources: Record<string, { Type: string; Properties?: object }> };
  return Object.values(Resources).some(({ Type, Properties }) => {
    const x = extra[Type];
    return !!x && (!x.cfn || Object.keys(Properties ?? {}).some((p) => p in x.props));
  });
}

export function bundle(root: string = ROOT): RuleBundle {
  const extra = (JSON.parse(fs.readFileSync(path.join(root, 'model', 'extra.json'), 'utf8')) as Extra).types;
  const rules = collectRules(root).map((r): PackedRule => {
    const rejectedBy = readRejectedBy(root, r);
    return { ...r, ...(rejectedBy && { rejectedBy }), ...(failsOnExtraName(root, r, extra) && { cfn: false as const }) };
  });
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
    if (!r.id.startsWith(native ? 'tf-' : 'pf-') && !KEPT_IDS.has(r.id)) throw new Error(`${r.id}: ids start with tf- in rules/terraform and pf- elsewhere`);
  }
  const { version } = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8')) as { version: string };
  return { schemaVersion: 1, version, libs, rules, extra };
}

if (require.main === module) {
  const b = bundle();
  const json = JSON.stringify(b);
  fs.mkdirSync(path.join(ROOT, 'dist'), { recursive: true });
  fs.writeFileSync(path.join(ROOT, 'dist', 'rules.json'), json);
  const kb = (n: number) => `${Math.round(n / 1024)} KB`;
  console.log(`${b.rules.length} rules, ${b.libs.length} helper modules -> dist/rules.json (${kb(json.length)}, ${kb(zlib.gzipSync(json).length)} gzipped)`);
}
