package cdk_preflight

import rego.v1

# 余裕分の割合は、予測の上に積む振る舞いを選んだときだけ使う。
violation contains make_diag_full("pf-autoscalingplans-predictive-capacity-buffer", "ERROR", name,
	sprintf("Properties.ScalingInstructions.%d.PredictiveScalingMaxCapacityBuffer", [i]),
	"PredictiveScalingMaxCapacityBehavior is SetMaxCapacityAboveForecastCapacity but there is no PredictiveScalingMaxCapacityBuffer",
	"Add PredictiveScalingMaxCapacityBuffer, a percentage",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-autoscalingplans-scalingplan.html") if {
	some name in resources_of_type("AWS::AutoScalingPlans::ScalingPlan")
	l := _pf_ll_raw(name, "Properties.ScalingInstructions")
	is_array(l)
	some i, s in l
	object.get(s, "PredictiveScalingMaxCapacityBehavior", null) == "SetMaxCapacityAboveForecastCapacity"
	_pf_doc_unset(s, "PredictiveScalingMaxCapacityBuffer")
}

violation contains make_diag_full("pf-autoscalingplans-predictive-capacity-buffer", "ERROR", name,
	sprintf("Properties.ScalingInstructions.%d.PredictiveScalingMaxCapacityBuffer", [i]),
	sprintf("PredictiveScalingMaxCapacityBuffer is set with PredictiveScalingMaxCapacityBehavior %s, which does not use it", [b]),
	"Remove PredictiveScalingMaxCapacityBuffer, or use SetMaxCapacityAboveForecastCapacity",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-autoscalingplans-scalingplan.html") if {
	some name in resources_of_type("AWS::AutoScalingPlans::ScalingPlan")
	l := _pf_ll_raw(name, "Properties.ScalingInstructions")
	is_array(l)
	some i, s in l
	b := object.get(s, "PredictiveScalingMaxCapacityBehavior", null)
	b in {"SetForecastCapacityToMaxCapacity", "SetMaxCapacityToForecastCapacity"}
	_pf_doc_set(s, "PredictiveScalingMaxCapacityBuffer")
}
