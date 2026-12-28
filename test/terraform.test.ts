/** Rules of rules/terraform read Terraform types, so they are not in the pack that the other tests load. */
import * as fs from 'fs';
import * as path from 'path';
import { bundle, ROOT } from '../scripts/bundle';
import { loadEngine, validateTemplate } from '../src/private/enforce';

const { libs, rules } = bundle();
const engine = loadEngine();

describe.each(rules.filter((r) => r.service === 'terraform').map((r) => [r.id, r] as const))('%s', (id, rule) => {
  const dir = path.join(ROOT, 'rules', rule.service, id, 'templates');
  const rego = new engine.RegoEngine({ customRules: [...libs, rule].map((m) => ({ name: 'id' in m ? m.id : m.name, content: m.rego })) });
  const found = (file: string): string[] => (validateTemplate(rego, new engine.TemplateFile(path.join(dir, file)), {}).diagnostics ?? [])
    .filter((d: { ruleId: string }) => d.ruleId === id)
    .map((d: { entity?: { logicalId?: string } }) => d.entity?.logicalId);

  test.each(fs.readdirSync(dir))('%s', (file) => {
    if (file.startsWith('fail')) expect(found(file)).not.toEqual([]);
    else expect(found(file)).toEqual([]);
  });
});
