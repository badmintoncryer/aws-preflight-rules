package cdk_preflight

import rego.v1

# 本番とシャドーのどちらの variant にも書ける。
violation contains make_diag_full("pf-sagemaker-prefix-aware-routing-config", "ERROR", name,
	sprintf("Properties.%s.%d.RoutingConfig.PrefixAwareRoutingConfig", [k, i]),
	sprintf("PrefixAwareRoutingConfig is set but RoutingStrategy is %s", [s]),
	"Set RoutingStrategy to PREFIX_AWARE, or remove PrefixAwareRoutingConfig",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-sagemaker-endpointconfig.html") if {
	some name in resources_of_type("AWS::SageMaker::EndpointConfig")
	some k in ["ProductionVariants", "ShadowProductionVariants"]
	l := _pf_ll_raw(name, sprintf("Properties.%s", [k]))
	is_array(l)
	some i, v in l
	r := object.get(v, "RoutingConfig", null)
	_pf_doc_set(r, "PrefixAwareRoutingConfig")
	s := object.get(r, "RoutingStrategy", null)
	is_string(s)
	s != "PREFIX_AWARE"
}
