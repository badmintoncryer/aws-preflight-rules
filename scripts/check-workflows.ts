/**
 * This repository is public, and some of its workflows can assume a role in an AWS account. Checks that nobody else can
 * make them do it: a workflow that asks for an OIDC token starts by schedule or by hand only, runs on main only, and no
 * workflow uses a trigger that runs a stranger's code with this repository's permissions.
 */
import * as fs from 'fs';
import * as path from 'path';
import * as YAML from 'yaml';

const dir = path.join(__dirname, '..', '.github', 'workflows');
const problems: string[] = [];
for (const f of fs.readdirSync(dir)) {
  const w = YAML.parse(fs.readFileSync(path.join(dir, f), 'utf8'));
  const say = (s: string) => problems.push(`${f}: ${s}`);
  const on = typeof w.on === 'string' ? [w.on] : Array.isArray(w.on) ? w.on : Object.keys(w.on);
  for (const t of ['pull_request_target', 'workflow_run', 'issue_comment']) if (on.includes(t)) say(`do not use ${t}`);
  if (!w.permissions) say('set permissions at the top');
  const oidc = (p: any) => p === 'write-all' || p?.['id-token'] === 'write';
  if (oidc(w.permissions)) say('give id-token to a job, not to the workflow');
  for (const [name, job] of Object.entries<any>(w.jobs)) {
    if (!oidc(job.permissions)) {
      if (JSON.stringify(job).includes('configure-aws-credentials')) say(`${name}: uses AWS without id-token`);
      continue;
    }
    if (on.some((t: string) => !['schedule', 'workflow_dispatch'].includes(t))) say(`${name}: may use AWS, so only schedule and workflow_dispatch may start it`);
    if (!String(job.if ?? '').includes("github.ref == 'refs/heads/main'")) say(`${name}: may use AWS, so it needs if: github.ref == 'refs/heads/main'`);
  }
  // An input or a branch name inside run would become shell code
  for (const m of fs.readFileSync(path.join(dir, f), 'utf8').matchAll(/run:.*\$\{\{\s*(inputs|github\.(event|head_ref))[^}]*\}\}/g)) say(`pass it through env instead: ${m[0]}`);
}
if (problems.length > 0) throw new Error(`workflows:\n  ${problems.join('\n  ')}`);
console.log('workflows ok');
