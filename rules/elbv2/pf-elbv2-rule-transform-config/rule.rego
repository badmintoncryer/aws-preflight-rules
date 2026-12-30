package cdk_preflight

import rego.v1

# スキーマは 2 つの設定をどちらも任意としている。
_pf_elbtr_fields := {"url-rewrite": "UrlRewriteConfig", "host-header-rewrite": "HostHeaderRewriteConfig"}

violation contains make_diag_full("pf-elbv2-rule-transform-config", "ERROR", name,
	sprintf("Properties.Transforms.%d.%s", [i, k]),
	sprintf("the transform has no %s, which its Type needs", [k]),
	"Add the config that matches the Type",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-elasticloadbalancingv2-listenerrule.html") if {
	some name in resources_of_type("AWS::ElasticLoadBalancingV2::ListenerRule")
	l := _pf_ll_raw(name, "Properties.Transforms")
	is_array(l)
	some i, t in l
	k := _pf_elbtr_fields[object.get(t, "Type", null)]
	_pf_doc_unset(t, k)
}
