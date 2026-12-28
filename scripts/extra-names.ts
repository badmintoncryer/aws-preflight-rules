/**
 * The engine stops every name that CloudFormation does not have as an unknown type or property.
 * For the names of model/extra.yaml that is no overlap with a rule, and no fault of a template.
 */
import extra from '../model/extra.json';

const TYPES = extra.types as Record<string, { cfn: boolean; props: Record<string, unknown> }>;

export function isExtraName(d: { ruleId: string; propertyPath?: string; entity?: { resourceType?: string } }): boolean {
  const t = TYPES[d.entity?.resourceType ?? ''];
  if (!t) return false;
  if (d.ruleId === 'F3006') return !t.cfn;
  return d.ruleId === 'F3002' && (d.propertyPath ?? '').replace(/^Properties\./, '') in t.props;
}
