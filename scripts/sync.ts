/**
 * The copy until the migration is over. Takes everything that is about the rules from a checkout of cdk-preflight:
 * the rules, the tools that verify them, their tests, and the guides. What only the CDK side needs stays there.
 * rules/terraform and the files this repository wrote itself are left alone.
 *
 *   npm run sync -- ../cdk-preflight
 */
import { execFileSync } from 'child_process';
import * as fs from 'fs';
import * as path from 'path';
import { ROOT } from './bundle';

const from = process.argv[2];
if (!from || !fs.existsSync(path.join(from, 'rules', '_lib'))) throw new Error('usage: npm run sync -- <cdk-preflight checkout>');

/** What stays in cdk-preflight, by folder */
const STAYS: Record<string, string[]> = {
  bench: ['perf.ts', 'verify-quota.sh'], // the speed and the quota check of the CDK plugin
  scripts: ['smoke.sh'], // the published npm package
  test: ['cli.test.ts', 'conditions.test.ts', 'exports.test.ts', 'loader.test.ts', 'pr-report.test.ts', 'quota.test.ts'],
};
/** How cdk-preflight runs a rule on a template. The tools use the same code, so that they judge what CDK users will see */
const EVALUATOR = ['conditions.ts', 'enforce.ts', 'quota.ts'];

/** rules/terraform is not in cdk-preflight, so what cdk-preflight generates has to leave it out */
const structure = (s: string) => {
  const from = 'const rules = collectRules(root);';
  if (!s.includes(from)) throw new Error('test/structure.test.ts has changed');
  return s.replaceAll(from, "const rules = collectRules(root).filter((r) => r.service !== 'terraform');");
};
/** Commands as they are typed in this repository */
const here = (s: string) =>
  s
    .replace(/npx ts-node --transpile-only --project (?:"\$HERE\/\.\.\/)?test\/tsconfig\.json"? /g, 'npx tsx ')
    .replace(/npx projen build\b/g, 'npm run build')
    .replace(/npx projen ([a-z-]+)/g, 'npm run $1');

const GUIDE = fs.readFileSync(path.join(ROOT, 'migration', 'agents-header.md'), 'utf8');
const SKILL = fs.readFileSync(path.join(ROOT, 'migration', 'skill-footer.md'), 'utf8');

const list = path.join(ROOT, 'cdk-preflight.files');
const before = fs.existsSync(list) ? fs.readFileSync(list, 'utf8').split('\n').filter(Boolean) : [];
for (const f of before) fs.rmSync(path.join(ROOT, f), { force: true });
const copied: string[] = [];
const copy = (f: string, change?: (s: string) => string) => {
  const to = path.join(ROOT, f);
  fs.mkdirSync(path.dirname(to), { recursive: true });
  if (change) fs.writeFileSync(to, change(fs.readFileSync(path.join(from, f), 'utf8')));
  else fs.copyFileSync(path.join(from, f), to);
  fs.chmodSync(to, fs.statSync(path.join(from, f)).mode);
  copied.push(f);
};
const tracked = (dir: string) => execFileSync('git', ['-C', from, 'ls-files', dir], { encoding: 'utf8' }).split('\n').filter(Boolean);

const to = path.join(ROOT, 'rules');
for (const e of fs.readdirSync(to)) if (e !== 'terraform') fs.rmSync(path.join(to, e), { recursive: true });
fs.cpSync(path.join(from, 'rules'), to, { recursive: true });

for (const [dir, stays] of Object.entries(STAYS)) {
  for (const f of tracked(dir)) {
    if (stays.includes(f.slice(dir.length + 1))) continue;
    // bundle-rules.ts stays as it is, because its text ends up in what cdk-preflight generates
    const code = /\.(ts|sh|py)$/.test(f) && f !== 'scripts/bundle-rules.ts';
    copy(f, f === 'test/structure.test.ts' ? structure : code ? here : undefined);
  }
}
for (const f of EVALUATOR) copy(`src/private/${f}`);
for (const f of tracked('.claude/skills')) copy(f, (s) => `${here(s).trimEnd()}\n\n${SKILL}`);
copy('AGENTS.md', (s) => `${GUIDE}\n${here(s)}`);
fs.writeFileSync(list, copied.sort().join('\n') + '\n');

// redundancy-scan looks up the oldest aws-cdk-lib that cdk-preflight supports
const read = (f: string) => JSON.parse(fs.readFileSync(f, 'utf8'));
const pkg = read(path.join(ROOT, 'package.json'));
const floor = read(path.join(from, 'package.json')).peerDependencies['aws-cdk-lib'];
if (pkg.peerDependencies['aws-cdk-lib'] !== floor) {
  pkg.peerDependencies['aws-cdk-lib'] = floor;
  fs.writeFileSync(path.join(ROOT, 'package.json'), JSON.stringify(pkg, null, 2) + '\n');
  execFileSync('npm', ['install', '--package-lock-only', '--ignore-scripts'], { cwd: ROOT, stdio: 'inherit' });
}

const ref = execFileSync('git', ['-C', from, 'rev-parse', 'HEAD'], { encoding: 'utf8' });
fs.writeFileSync(path.join(ROOT, 'cdk-preflight.ref'), ref);
console.log(`synced ${copied.length} files and the rules from cdk-preflight ${ref.trim()}`);
