package cdk_preflight

import rego.v1

# pf-cloudwatch-alarm-tags-propagation-include-exclude-exclusive の複合アラーム版。
violation contains make_diag_full("pf-cloudwatch-composite-tags-propagation-include-exclude-exclusive", "ERROR", name,
	"Properties.ActionConfiguration.AlarmTagsPropagation",
	"AlarmTagsPropagation sets both IncludedTagKeys and ExcludedTagKeys; a composite alarm takes one of them, not both",
	"Keep only one of IncludedTagKeys and ExcludedTagKeys",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cloudwatch-compositealarm.html") if {
	some name in resources_of_type("AWS::CloudWatch::CompositeAlarm")
	p := _pf_doc(name, "Properties.ActionConfiguration.AlarmTagsPropagation")
	_pf_doc_set(p, "IncludedTagKeys")
	_pf_doc_set(p, "ExcludedTagKeys")
}
