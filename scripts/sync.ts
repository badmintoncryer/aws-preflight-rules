/**
 * The copy until the migration is over. Takes rules/ and bundle-rules.ts from a checkout of cdk-preflight
 * as they are. It leaves rules/terraform alone, because this repository is its source.
 *
 *   npm run sync -- ../cdk-preflight
 */
import { execFileSync } from 'child_process';
import * as fs from 'fs';
import * as path from 'path';
import { ROOT } from './bundle';

const from = process.argv[2];
if (!from || !fs.existsSync(path.join(from, 'rules', '_lib'))) throw new Error('usage: npm run sync -- <cdk-preflight checkout>');
const to = path.join(ROOT, 'rules');
for (const e of fs.readdirSync(to)) if (e !== 'terraform') fs.rmSync(path.join(to, e), { recursive: true });
fs.cpSync(path.join(from, 'rules'), to, { recursive: true });
fs.copyFileSync(path.join(from, 'scripts', 'bundle-rules.ts'), path.join(ROOT, 'scripts', 'bundle-rules.ts'));
const ref = execFileSync('git', ['-C', from, 'rev-parse', 'HEAD'], { encoding: 'utf8' });
fs.writeFileSync(path.join(ROOT, 'cdk-preflight.ref'), ref);
console.log(`synced from cdk-preflight ${ref.trim()}`);
