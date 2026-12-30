package cdk_preflight

import rego.v1

# PredictiveScalingMode を書くと、負荷のメトリクスが 1 つだけ要る。
violation contains make_diag_full("pf-autoscalingplans-predictive-load-metric", "ERROR", name,
	sprintf("Properties.ScalingInstructions.%d.PredictiveScalingMode", [i]),
	"PredictiveScalingMode is set without a load metric to forecast from",
	"Add PredefinedLoadMetricSpecification or CustomizedLoadMetricSpecification",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-autoscalingplans-scalingplan.html") if {
	some name in resources_of_type("AWS::AutoScalingPlans::ScalingPlan")
	l := _pf_ll_raw(name, "Properties.ScalingInstructions")
	is_array(l)
	some i, s in l
	_pf_doc_set(s, "PredictiveScalingMode")
	_pf_doc_unset(s, "PredefinedLoadMetricSpecification")
	_pf_doc_unset(s, "CustomizedLoadMetricSpecification")
}

violation contains make_diag_full("pf-autoscalingplans-predictive-load-metric", "ERROR", name,
	sprintf("Properties.ScalingInstructions.%d.CustomizedLoadMetricSpecification", [i]),
	"the scaling instruction has both PredefinedLoadMetricSpecification and CustomizedLoadMetricSpecification",
	"Keep only one of the two load metric specifications",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-autoscalingplans-scalingplan.html") if {
	some name in resources_of_type("AWS::AutoScalingPlans::ScalingPlan")
	l := _pf_ll_raw(name, "Properties.ScalingInstructions")
	is_array(l)
	some i, s in l
	_pf_doc_set(s, "PredefinedLoadMetricSpecification")
	_pf_doc_set(s, "CustomizedLoadMetricSpecification")
}
