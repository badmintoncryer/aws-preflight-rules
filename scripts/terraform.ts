/**
 * Shows what rules do on Terraform, with the mapping of a terraform-provider-preflight checkout. See docs/terraform.md.
 *
 *   npm run terraform -- <rule id> ...
 *
 * Looks for the checkout in .terraform-provider-preflight, then next to this repository. TERRAFORM_PROVIDER_PREFLIGHT changes it.
 */
import { execFileSync } from 'child_process';
import * as fs from 'fs';
import * as path from 'path';
import { ROOT } from './bundle';

const places = [process.env.TERRAFORM_PROVIDER_PREFLIGHT, path.join(ROOT, '.terraform-provider-preflight'), path.join(ROOT, '..', 'terraform-provider-preflight')];
const dir = places.find((d) => d && fs.existsSync(path.join(d, 'scripts', 'explain.js')));
if (!dir) throw new Error('check out badmintoncryer/terraform-provider-preflight next to this repository and run npm ci there');
if (process.argv.length < 3) throw new Error('usage: npm run terraform -- <rule id> ...');
execFileSync('npm', ['run', '-s', 'bundle'], { cwd: ROOT, stdio: ['ignore', 'ignore', 'inherit'] });
execFileSync('node', [path.join('scripts', 'explain.js'), ...process.argv.slice(2)], { cwd: dir, stdio: 'inherit', env: { ...process.env, RULES: ROOT } });
