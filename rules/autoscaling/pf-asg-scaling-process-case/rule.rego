package cdk_preflight

import rego.v1

_pf_asgproc_names := {
	"AZRebalance",
	"AddToLoadBalancer",
	"AlarmNotification",
	"HealthCheck",
	"InstanceRefresh",
	"Launch",
	"ReplaceUnhealthy",
	"ScheduledActions",
	"Terminate",
}

# AWS adds processes, so an unknown name is not judged, only a known one in another case
violation contains make_diag_full("pf-asg-scaling-process-case", "ERROR", name, sprintf("Properties.ScalingProcesses.%d", [i]),
	sprintf("'%s' is written %s; SuspendProcesses fails with \"Request contained illegal suspendable process names\"", [p, right]),
	sprintf("Write %s", [right]), "https://docs.aws.amazon.com/autoscaling/ec2/APIReference/API_SuspendProcesses.html") if {
	some name in resources_of_type("AWS::AutoScaling::AutoScalingGroup")
	some i, _ in resolve(name, "Properties.ScalingProcesses")
	p := _pf_lit(name, sprintf("Properties.ScalingProcesses.%d", [i]))
	is_string(p)
	some right in _pf_asgproc_names
	lower(p) == lower(right)
	p != right
}
