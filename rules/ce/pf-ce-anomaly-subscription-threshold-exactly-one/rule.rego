package cdk_preflight

import rego.v1

# スキーマはどちらも任意としている。
violation contains make_diag_full("pf-ce-anomaly-subscription-threshold-exactly-one", "ERROR", name,
	"Properties.ThresholdExpression",
	"the subscription has neither Threshold nor ThresholdExpression",
	"Add ThresholdExpression",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ce-anomalysubscription.html") if {
	some name in resources_of_type("AWS::CE::AnomalySubscription")
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, "Threshold")
	_pf_doc_unset(p, "ThresholdExpression")
}

violation contains make_diag_full("pf-ce-anomaly-subscription-threshold-exactly-one", "ERROR", name,
	"Properties.Threshold",
	"the subscription has both Threshold and ThresholdExpression",
	"Keep ThresholdExpression and remove Threshold",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ce-anomalysubscription.html") if {
	some name in resources_of_type("AWS::CE::AnomalySubscription")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "Threshold")
	_pf_doc_set(p, "ThresholdExpression")
}
