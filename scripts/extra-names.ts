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

/** Whether a template uses such a name. The emulators sweep what CloudFormation would call, so they leave it out. */
export function usesExtraName(template: any): boolean {
  return Object.values<any>(template.Resources).some((r) => {
    const t = TYPES[r.Type];
    return !!t && (!t.cfn || Object.keys(r.Properties ?? {}).some((p) => p in t.props));
  });
}
