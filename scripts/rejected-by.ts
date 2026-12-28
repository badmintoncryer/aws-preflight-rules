/**
 * Who says no. Nearly always the AWS service, and then the rule holds for every tool, so only the exceptions are written in meta.yaml:
 *
 *   rejectedBy: cloudformation   it only happens through CloudFormation: its schema or a resource handler says no where the API does not,
 *                                or the setting works only there (ZipFile). Not used on Terraform. Say in repro.evidence how you know
 *   rejectedBy: provider         the Terraform AWS provider, before it calls AWS. Only in rules/terraform
 */
import * as fs from 'fs';
import * as path from 'path';
import * as YAML from 'yaml';
import type { BundledRule } from './bundle-rules';

export type RejectedBy = 'cloudformation' | 'provider';

export function rejectedByProblem(value: unknown, service: string): string | undefined {
  if (value === undefined) return undefined;
  if (value === 'service') return 'meta.rejectedBy: leave it out when the service rejects it';
  if (value !== 'cloudformation' && value !== 'provider') return 'meta.rejectedBy must be cloudformation or provider';
  if ((value === 'provider') !== (service === 'terraform')) return `meta.rejectedBy: ${value} does not go in rules/${service}`;
  return undefined;
}

export function readRejectedBy(root: string, r: BundledRule): RejectedBy | undefined {
  const raw = fs.readFileSync(path.join(root, 'rules', r.service, r.id, 'meta.yaml'), 'utf8');
  if (!/^rejectedBy:/m.test(raw)) return undefined;
  const value = (YAML.parse(raw) as { rejectedBy?: unknown }).rejectedBy;
  const problem = rejectedByProblem(value, r.service);
  if (problem) throw new Error(`${r.id}: ${problem}`);
  return value as RejectedBy;
}
