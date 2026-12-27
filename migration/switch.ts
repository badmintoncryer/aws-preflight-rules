/**
 * The commit of the switch (migration/README.md, step 7). Turns the schedules on, ends the daily copy, and deletes this folder.
 *
 *   npx tsx migration/switch.ts
 */
import * as fs from 'fs';
import * as path from 'path';

const ROOT = path.join(__dirname, '..');
const file = (f: string) => path.join(ROOT, f);
const read = (f: string) => fs.readFileSync(file(f), 'utf8');
const drop = (f: string) => fs.rmSync(file(f), { recursive: true });
/** Every change has to find its place. A miss means that a file has changed since this was written */
function edit(f: string, ...changes: [RegExp, string][]) {
  let s = read(f);
  for (const [from, to] of changes) {
    if (!from.test(s)) throw new Error(`${f}: did not find ${from}`);
    s = s.replace(from, to);
  }
  fs.writeFileSync(file(f), s);
}

for (const w of ['monthly-verify', 'leftover-check', 'monthly-crossrule']) {
  edit(`.github/workflows/${w}.yml`, [/^#\n# NOT RUNNING YET:.*\n(?:# .*\n)*/m, ''], [/^( *)# MIGRATION /gm, '$1']);
}
edit('.github/workflows/ci.yml', [/ {6}# Until the migration is over: not one byte[\s\S]*?npm run compare -- \.cdk-preflight\n/, '']);
edit('README.md', [/> \*\*Status: in migration\.\*\*(?:.*\n)(?:> .*\n)*\n/, '']);
edit('tsconfig.json', [/\s*"scripts\/compare\.ts",/, ''], [/\s*"scripts\/sync\.ts",/, '']);
edit('.gitignore', [/^\.cdk-preflight\/\n/m, '']);

const pkg = JSON.parse(read('package.json'));
delete pkg.scripts.sync;
delete pkg.scripts.compare;
fs.writeFileSync(file('package.json'), JSON.stringify(pkg, null, 2) + '\n');

edit(
  'AGENTS.md',
  [/^<!-- Copied from cdk-preflight every day.*-->\n\n/, ''],
  [/^> - \*\*Until the migration is over, change rules in cdk-preflight\.\*\*.*\n/m, ''],
);
const skills = '.claude/skills';
for (const s of fs.readdirSync(file(skills))) edit(`${skills}/${s}/SKILL.md`, [/<!-- Added in aws-preflight-rules.*-->\n/, '']);

fs.cpSync(file('migration/issue-templates'), file('.github/ISSUE_TEMPLATE'), { recursive: true });
for (const f of ['.github/workflows/sync.yml', '.github/workflows/oidc-subject.yml', 'scripts/sync.ts', 'scripts/compare.ts']) drop(f);
for (const f of ['cdk-preflight.files', 'cdk-preflight.ref', 'migration/README.md', 'migration/agents-header.md', 'migration/skill-footer.md']) drop(f);
for (const f of ['migration/issue-templates', 'migration/switch.ts']) drop(f);
console.log('switched. migration/aws-role.sh stays until cdk-preflight is out of the trust policy of the role');
