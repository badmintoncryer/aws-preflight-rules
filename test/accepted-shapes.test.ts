/**
 * Templates that AWS is known to accept and that a rule once reported (test/accepted/<rule-id>.<name>.json).
 * `Metadata.accepted` says how it is known. The rule must not report them as an error. Other rules may:
 * a shape is kept as small as it was found.
 */
import * as fs from 'fs';
import * as path from 'path';
import { PreflightEnforcePlugin } from '../src/private/enforce';
import { BUNDLED_RULES } from '../src/rules.generated';

const DIR = path.join(__dirname, 'accepted');
const plugin = new PreflightEnforcePlugin(BUNDLED_RULES, false);

test.each(fs.readdirSync(DIR).filter((f) => f.endsWith('.json')).sort())('%s', (file) => {
  const id = file.split('.')[0];
  expect(BUNDLED_RULES.some((r) => r.id === id)).toBe(true);
  const { accepted, region } = JSON.parse(fs.readFileSync(path.join(DIR, file), 'utf8')).Metadata;
  expect(accepted).toMatch(/\S/);
  const st = { templatePath: path.join(DIR, file), stackConstructPath: file, region, accountId: '123456789012' };
  const errors = plugin.validate({ stackTemplates: [st] } as any).violations.filter((v) => v.ruleName === id && v.severity === 'error');
  expect(errors.map((v) => v.description)).toEqual([]);
});
