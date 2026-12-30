package cdk_preflight

import rego.v1

# @data_format で選べるのは OTLP の宛先だけ。
violation contains make_diag_full("pf-logs-subscription-data-format-destination", "ERROR", name,
	"Properties.FieldSelectionCriteria",
	"FieldSelectionCriteria uses @data_format, which works only for an OTLP destination, but the filter sends to DestinationArn",
	"Select by another system field, such as @aws.account",
	"https://docs.aws.amazon.com/AmazonCloudWatchLogs/latest/APIReference/API_PutSubscriptionFilter.html") if {
	some name in resources_of_type("AWS::Logs::SubscriptionFilter")
	c := _pf_lit(name, "Properties.FieldSelectionCriteria")
	is_string(c)
	contains(c, "@data_format")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "DestinationArn")
}
