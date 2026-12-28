/**
 * Checks that every rule fires on its own fail template and stays silent on its pass template.
 * One engine per service. Services are handed to child processes from the largest down, and run in parallel.
 */
import { fork } from 'child_process';
import * as fs from 'fs';
import * as os from 'os';
import * as path from 'path';
import * as engine from '@aws/cloudformation-validate';
import { bundle, ROOT, type RuleBundle } from './bundle';
import { type BundledRule, failVariants, readRegressions, regressionFile } from './bundle-rules';

const ACCOUNT = '123456789012';
const DEFAULT_REGION = 'us-east-1';

function checkService(b: RuleBundle, rules: BundledRule[]): string[] {
  const engines = new Map<string, InstanceType<typeof engine.RegoEngine>>();
  const engineFor = (region: string): InstanceType<typeof engine.RegoEngine> => {
    let e = engines.get(region);
    if (!e) {
      e = new engine.RegoEngine({
        customRules: [
          ...b.libs.map((l) => ({ name: l.name, content: l.rego })),
          ...rules.map((r) => ({ name: r.id, content: r.rego })),
          { name: '_deploy_environment', content: `package cdk_preflight\n\nimport rego.v1\n\ndeploy_region := "${region}"\n\ndeploy_account := "${ACCOUNT}"\n` },
        ],
      });
      engines.set(region, e);
    }
    return e;
  };
  /** The ids of the rules in this pack that fired on the template. */
  const fired = (file: string, region: string): string[] => {
    const content = new engine.TemplateContent(fs.readFileSync(file, 'utf8'), file);
    const report = engineFor(region).validateTemplate(content, { pseudoParameterOverrides: { accountId: ACCOUNT, region }, disableBuiltinRules: true });
    return report.diagnostics.map((d) => d.ruleId).filter((id) => /^(pf|tf)-/.test(id));
  };
  const problems: string[] = [];
  for (const r of rules) {
    const dir = path.join(ROOT, 'rules', r.service, r.id);
    const file = (name: string) => path.join(dir, 'templates', name);
    const region = r.fixtureRegion ?? DEFAULT_REGION;
    for (const name of ['fail.template.json', ...failVariants(fs.readdirSync(path.join(dir, 'templates'))).map((n) => `fail.${n}.template.json`)]) {
      if (!fired(file(name), region).includes(r.id)) problems.push(`${r.id}: does not fire on ${name}`);
    }
    const others = fired(file('pass.template.json'), region);
    if (others.length > 0) problems.push(`${r.id}: pass.template.json is flagged by ${[...new Set(others)].join(', ')}`);
    for (const g of readRegressions(dir)) {
      if (fired(file(regressionFile(g.issue)), g.region ?? region).includes(r.id)) problems.push(`${r.id}: false positive #${g.issue} is back`);
    }
  }
  return problems;
}

async function main(): Promise<void> {
  const b = bundle();
  const only = process.argv[2];
  const services = [...Map.groupBy(b.rules, (r) => r.service)].filter(([s]) => !only || s === only).sort((x, y) => y[1].length - x[1].length);
  if (services.length === 0) throw new Error(`no such service: ${only}`);
  const total = services.reduce((n, [, rs]) => n + rs.length, 0);
  const problems: string[] = [];
  let done = 0;
  await Promise.all(Array.from({ length: Math.min(os.availableParallelism(), services.length) }, () => new Promise<void>((resolve, reject) => {
    const child = fork(__filename, [], { env: { ...process.env, CHECK_RULES_WORKER: '1' } });
    const next = () => {
      const s = services.shift();
      if (s) child.send(s[0]);
      else child.disconnect();
    };
    child.on('message', (m: { ready?: true; problems?: string[] }) => {
      if (m.problems) {
        done += 1;
        problems.push(...m.problems);
      }
      next();
    });
    child.on('exit', (code) => (code === 0 ? resolve() : reject(new Error(`a worker exited with ${code}`))));
  })));
  for (const p of problems.sort()) console.error(p);
  console.log(`${total} rules in ${done} services: ${problems.length} problems`);
  if (problems.length > 0) process.exitCode = 1;
}

if (process.env.CHECK_RULES_WORKER) {
  const b = bundle();
  process.on('message', (service: string) => process.send!({ problems: checkService(b, b.rules.filter((r) => r.service === service)) }));
  process.send!({ ready: true });
} else {
  void main();
}
