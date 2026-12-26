/**
 * Rebuilds the generated file of cdk-preflight (src/rules.generated.ts) from dist/rules.json,
 * and checks that not one byte differs from what cdk-preflight itself generates.
 *
 *   npm run compare -- <a checkout at the commit in cdk-preflight.ref>
 */
import { execFileSync } from 'child_process';
import * as fs from 'fs';
import * as path from 'path';
import { ROOT, type RuleBundle } from './bundle';
import { collectLibs, collectRules, renderGenerated } from './bundle-rules';

const cdk = process.argv[2];
if (!cdk) throw new Error('usage: npm run compare -- <cdk-preflight checkout>');
const want = fs.readFileSync(path.join(ROOT, 'cdk-preflight.ref'), 'utf8').trim();
const head = execFileSync('git', ['-C', cdk, 'rev-parse', 'HEAD'], { encoding: 'utf8' }).trim();
if (head !== want) throw new Error(`the checkout is at ${head}, but cdk-preflight.ref says ${want}`);
const text = (f: string) => fs.readFileSync(f, 'utf8');
if (text(path.join(cdk, 'scripts', 'bundle-rules.ts')) !== text(path.join(ROOT, 'scripts', 'bundle-rules.ts'))) {
  throw new Error('scripts/bundle-rules.ts differs from cdk-preflight; run npm run sync');
}
const b = JSON.parse(text(path.join(ROOT, 'dist', 'rules.json'))) as RuleBundle;
const ours = renderGenerated(b.rules.filter((r) => r.service !== 'terraform'), b.libs);
const theirs = renderGenerated(collectRules(cdk), collectLibs(cdk));
if (ours !== theirs) {
  let i = 0;
  while (ours[i] === theirs[i]) i++;
  throw new Error(`the bundle differs from cdk-preflight at character ${i}: ${JSON.stringify(theirs.slice(i - 80, i + 80))}`);
}
console.log(`identical to cdk-preflight ${head.slice(0, 8)} (${ours.length} characters)`);
