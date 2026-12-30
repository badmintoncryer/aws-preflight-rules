package cdk_preflight

import rego.v1

# リストのどの要素を残すかを必ず言う。
violation contains make_diag_full("pf-logs-transformer-flattened-element", "ERROR", name,
	sprintf("Properties.TransformerConfig.%d.ListToMap.FlattenedElement", [i]),
	"Flatten is true but there is no FlattenedElement to say which element to keep",
	"Set FlattenedElement to first or last",
	"https://docs.aws.amazon.com/AmazonCloudWatchLogs/latest/APIReference/API_ListToMap.html") if {
	some name in resources_of_type("AWS::Logs::Transformer")
	l := _pf_ll_raw(name, "Properties.TransformerConfig")
	is_array(l)
	some i, x in l
	m := object.get(x, "ListToMap", null)
	_pf_lit(name, sprintf("Properties.TransformerConfig.%d.ListToMap.Flatten", [i])) == true
	_pf_doc_unset(m, "FlattenedElement")
}
