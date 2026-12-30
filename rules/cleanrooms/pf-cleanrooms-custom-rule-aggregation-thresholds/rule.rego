package cdk_preflight

import rego.v1

# スキーマは同じ Custom の中に並べているだけで、組み合わせを制限していない。
violation contains make_diag_full("pf-cleanrooms-custom-rule-aggregation-thresholds", "ERROR", name,
	sprintf("Properties.AnalysisRules.%d.Policy.V1.Custom.AggregationThresholds", [i]),
	"the custom rule has both AggregationThresholds and DifferentialPrivacy",
	"Keep only one of AggregationThresholds and DifferentialPrivacy",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cleanrooms-configuredtable.html") if {
	some name in resources_of_type("AWS::CleanRooms::ConfiguredTable")
	l := _pf_ll_raw(name, "Properties.AnalysisRules")
	is_array(l)
	some i, r in l
	object.get(r, "Type", null) == "CUSTOM"
	c := object.get(r, ["Policy", "V1", "Custom"], null)
	is_object(c)
	_pf_doc_set(c, "AggregationThresholds")
	_pf_doc_set(c, "DifferentialPrivacy")
}

violation contains make_diag_full("pf-cleanrooms-custom-rule-aggregation-thresholds", "ERROR", name,
	sprintf("Properties.AnalysisRules.%d.Policy.V1.Custom.AggregationThresholds", [i]),
	"the custom rule has AggregationThresholds but AllowedAnalyses allows only jobs",
	"Remove AggregationThresholds, or allow queries",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cleanrooms-configuredtable.html") if {
	some name in resources_of_type("AWS::CleanRooms::ConfiguredTable")
	l := _pf_ll_raw(name, "Properties.AnalysisRules")
	is_array(l)
	some i, r in l
	object.get(r, "Type", null) == "CUSTOM"
	c := object.get(r, ["Policy", "V1", "Custom"], null)
	is_object(c)
	_pf_doc_set(c, "AggregationThresholds")
	object.get(c, "AllowedAnalyses", null) == ["ANY_JOB"]
}
