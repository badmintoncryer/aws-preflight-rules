/**
 * Splits the services into groups with about the same number of rules, for the matrix of a workflow.
 * Computed from rules/ on every run, so a new service never has to be added to a workflow.
 *
 *   tsx scripts/service-groups.ts 4   ->  groups=["lambda ecs ...", ...]
 */
import * as fs from 'fs';
import * as path from 'path';

const root = path.join(__dirname, '..', 'rules');
const n = Number(process.argv[2]);
const groups = Array.from({ length: n }, () => ({ size: 0, services: [] as string[] }));
const services = fs
  .readdirSync(root)
  .filter((s) => !s.startsWith('_') && s !== 'terraform' && fs.statSync(path.join(root, s)).isDirectory())
  .map((s) => ({ s, size: fs.readdirSync(path.join(root, s)).length }))
  .sort((a, b) => b.size - a.size || a.s.localeCompare(b.s));
for (const { s, size } of services) {
  const g = groups.reduce((a, b) => (b.size < a.size ? b : a));
  g.size += size;
  g.services.push(s);
}
console.log(`groups=${JSON.stringify(groups.map((g) => g.services.join(' ')))}`);
