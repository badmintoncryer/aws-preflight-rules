package cdk_preflight

import rego.v1

_pf_asgpols_url := "https://docs.aws.amazon.com/autoscaling/ec2/APIReference/API_PutScalingPolicy.html"

_pf_asgpols_pair := ["PredefinedMetricPairSpecification"]

_pf_asgpols_load := ["PredefinedLoadMetricSpecification", "CustomizedLoadMetricSpecification"]

_pf_asgpols_scaling := ["PredefinedScalingMetricSpecification", "CustomizedScalingMetricSpecification"]

# The metric is written. An empty object is not counted as written or as missing: target tracking
# reads one as missing, and predictive scaling was not measured.
_pf_asgpols_set(s, k) if {
	_pf_doc_set(s, k)
	s[k] != {}
}

_pf_asgpols_known(s, k) if _pf_doc_unset(s, k)

_pf_asgpols_known(s, k) if _pf_asgpols_set(s, k)

_pf_asgpols_count(s, ks) := count([k | some k in ks; _pf_asgpols_set(s, k)])

violation contains make_diag_full("pf-asg-predictive-one-load-one-scaling", "ERROR", name,
	sprintf("Properties.PredictiveScalingConfiguration.MetricSpecifications.%d", [i]),
	sprintf("the metric specification has %d load metrics, %d scaling metrics and no metric pair; the policy create fails with \"A policy must have either one scaling metric and one load metric or one metric pair.\"", [loads, scalings]),
	"Give one load metric and one scaling metric, or PredefinedMetricPairSpecification alone", _pf_asgpols_url) if {
	some name in resources_of_type("AWS::AutoScaling::ScalingPolicy")
	_pf_aslib_ptype(name) == "PredictiveScaling"
	some i, s in _pf_aslib_pmetrics(name)
	is_object(s)
	every k in array.concat(_pf_asgpols_pair, array.concat(_pf_asgpols_load, _pf_asgpols_scaling)) { _pf_asgpols_known(s, k) }
	_pf_asgpols_count(s, _pf_asgpols_pair) == 0
	loads := _pf_asgpols_count(s, _pf_asgpols_load)
	scalings := _pf_asgpols_count(s, _pf_asgpols_scaling)
	[loads, scalings] != [1, 1]
}
