package cdk_preflight

import rego.v1

# スキーマは Value を任意としている。
violation contains make_diag_full("pf-fis-stop-condition-value", "ERROR", name,
	sprintf("Properties.StopConditions.%d.Value", [i]),
	"the stop condition watches a CloudWatch alarm but has no Value with its ARN",
	"Set Value to the ARN of the alarm",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-fis-experimenttemplate.html") if {
	some name in resources_of_type("AWS::FIS::ExperimentTemplate")
	l := _pf_ll_raw(name, "Properties.StopConditions")
	is_array(l)
	some i, c in l
	object.get(c, "Source", null) == "aws:cloudwatch:alarm"
	_pf_doc_unset(c, "Value")
}

violation contains make_diag_full("pf-fis-stop-condition-value", "ERROR", name,
	sprintf("Properties.StopConditions.%d.Value", [i]),
	"the stop condition has source none but also a Value",
	"Remove Value, or set Source to aws:cloudwatch:alarm",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-fis-experimenttemplate.html") if {
	some name in resources_of_type("AWS::FIS::ExperimentTemplate")
	l := _pf_ll_raw(name, "Properties.StopConditions")
	is_array(l)
	some i, c in l
	object.get(c, "Source", null) == "none"
	_pf_doc_set(c, "Value")
}
