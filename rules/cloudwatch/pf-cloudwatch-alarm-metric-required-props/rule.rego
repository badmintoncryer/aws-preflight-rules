package cdk_preflight

import rego.v1

_pf_cwamrp_url := "https://docs.aws.amazon.com/AmazonCloudWatch/latest/APIReference/API_PutMetricAlarm.html"

# What PutMetricAlarm says when the property is missing from an alarm on MetricName.
_pf_cwamrp_answers := {
	"Namespace": "Namespace must not be blank",
	"Period": "Period must not be null",
	"ComparisonOperator": "ComparisonOperator must be one of GreaterThanOrEqualToThreshold, GreaterThanThreshold, LessThanThreshold, LessThanOrEqualToThreshold",
	"EvaluationPeriods": "PutMetricAlarm request should have valid EvaluationPeriods parameter",
}

# An alarm on one metric: MetricName is written, and neither Metrics nor a PromQL query is.
_pf_cwamrp_props(name) := p if {
	p := _pf_doc(name, "Properties")
	_pf_lit(name, "Properties.MetricName") != ""
	_pf_doc_unset(p, "Metrics")
	_pf_doc_unset(p, "EvaluationCriteria")
}

violation contains make_diag_full("pf-cloudwatch-alarm-metric-required-props", "ERROR", name,
	sprintf("Properties.%s", [k]),
	sprintf("the alarm watches MetricName but has no %s; PutMetricAlarm fails with \"%s\"", [k, answer]),
	sprintf("Add %s", [k]), _pf_cwamrp_url) if {
	some name in resources_of_type("AWS::CloudWatch::Alarm")
	p := _pf_cwamrp_props(name)
	some k, answer in _pf_cwamrp_answers
	_pf_doc_unset(p, k)
}

violation contains make_diag_full("pf-cloudwatch-alarm-metric-required-props", "ERROR", name,
	"Properties.Statistic",
	"the alarm watches MetricName but has neither Statistic nor ExtendedStatistic; PutMetricAlarm fails with \"PutMetricAlarm request should have a Statistic parameter\"",
	"Add Statistic (Average, Sum, ...) or ExtendedStatistic (p99, ...)", _pf_cwamrp_url) if {
	some name in resources_of_type("AWS::CloudWatch::Alarm")
	p := _pf_cwamrp_props(name)
	_pf_doc_unset(p, "Statistic")
	_pf_doc_unset(p, "ExtendedStatistic")
}
