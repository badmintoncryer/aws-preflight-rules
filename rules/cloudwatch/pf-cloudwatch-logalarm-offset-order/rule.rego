package cdk_preflight

import rego.v1

# どちらも「実行時刻の何秒前か」なので、終わりは始まりより小さい。
violation contains make_diag_full("pf-cloudwatch-logalarm-offset-order", "ERROR", name,
	"Properties.ScheduledQueryConfiguration.ScheduleConfiguration.EndTimeOffset",
	sprintf("EndTimeOffset %d is not less than StartTimeOffset %d; both count seconds back from the run, so the query window is empty", [e, s]),
	"Set EndTimeOffset below StartTimeOffset",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cloudwatch-logalarm.html") if {
	some name in resources_of_type("AWS::CloudWatch::LogAlarm")
	p := "Properties.ScheduledQueryConfiguration.ScheduleConfiguration"
	s := _pf_tonum(_pf_lit(name, sprintf("%s.StartTimeOffset", [p])))
	e := _pf_tonum(_pf_lit(name, sprintf("%s.EndTimeOffset", [p])))
	e >= s
}
