package cdk_preflight

import rego.v1

# M out of N の M が N を超えると PutLogAlarm が拒否する。スキーマは両方をただの整数としている。
violation contains make_diag_full("pf-cloudwatch-logalarm-query-results-order", "ERROR", name,
	"Properties.QueryResultsToAlarm",
	sprintf("QueryResultsToAlarm %d is more than QueryResultsToEvaluate %d; the alarm can never look at that many results", [m, n]),
	"Set QueryResultsToAlarm to QueryResultsToEvaluate or less",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cloudwatch-logalarm.html") if {
	some name in resources_of_type("AWS::CloudWatch::LogAlarm")
	m := _pf_tonum(_pf_lit(name, "Properties.QueryResultsToAlarm"))
	n := _pf_tonum(_pf_lit(name, "Properties.QueryResultsToEvaluate"))
	m > n
}
