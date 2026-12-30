package cdk_preflight

import rego.v1

# ANY_QUERY は誰の問い合わせでも通すので、書ける相手のアカウントを必ず名指しする。
violation contains make_diag_full("pf-cleanrooms-custom-rule-any-query-providers", "ERROR", name,
	sprintf("Properties.AnalysisRules.%d.Policy.V1.Custom.AllowedAnalysisProviders", [i]),
	"AllowedAnalyses has ANY_QUERY but there is no AllowedAnalysisProviders to say whose queries may run",
	"Add AllowedAnalysisProviders with the account IDs that may write queries",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cleanrooms-configuredtable.html") if {
	some name in resources_of_type("AWS::CleanRooms::ConfiguredTable")
	l := _pf_ll_raw(name, "Properties.AnalysisRules")
	is_array(l)
	some i, r in l
	object.get(r, "Type", null) == "CUSTOM"
	c := object.get(r, ["Policy", "V1", "Custom"], null)
	is_object(c)
	a := object.get(c, "AllowedAnalyses", null)
	is_array(a)
	"ANY_QUERY" in a
	_pf_doc_unset(c, "AllowedAnalysisProviders")
}
