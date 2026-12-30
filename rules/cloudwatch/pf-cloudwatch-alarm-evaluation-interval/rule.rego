package cdk_preflight

import rego.v1

# PromQL のアラームは EvaluationInterval が要り、MetricName / Metrics のアラームは Period を使うので持てない。スキーマはどちらも任意としている。
violation contains make_diag_full("pf-cloudwatch-alarm-evaluation-interval", "ERROR", name,
	"Properties.EvaluationInterval",
	"the alarm has EvaluationCriteria but no EvaluationInterval; a PromQL alarm needs both",
	"Add EvaluationInterval, in seconds",
	"https://docs.aws.amazon.com/AmazonCloudWatch/latest/APIReference/API_PutMetricAlarm.html") if {
	some name in resources_of_type("AWS::CloudWatch::Alarm")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "EvaluationCriteria")
	_pf_doc_unset(p, "EvaluationInterval")
}

violation contains make_diag_full("pf-cloudwatch-alarm-evaluation-interval", "ERROR", name,
	"Properties.EvaluationInterval",
	"EvaluationInterval is set on an alarm that has no EvaluationCriteria; metric alarms use Period instead",
	"Remove EvaluationInterval and set Period",
	"https://docs.aws.amazon.com/AmazonCloudWatch/latest/APIReference/API_PutMetricAlarm.html") if {
	some name in resources_of_type("AWS::CloudWatch::Alarm")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "EvaluationInterval")
	_pf_doc_unset(p, "EvaluationCriteria")
}
