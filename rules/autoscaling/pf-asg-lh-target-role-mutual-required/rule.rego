package cdk_preflight

import rego.v1

_pf_asglhtr_url := "https://docs.aws.amazon.com/autoscaling/ec2/APIReference/API_PutLifecycleHook.html"

violation contains make_diag_full("pf-asg-lh-target-role-mutual-required", "ERROR", name,
	"Properties.NotificationTargetARN",
	"RoleARN is set but NotificationTargetARN is not; the hook create fails with \"'NotificationTargetARN' parameter required when 'RoleARN' parameter is specified\"",
	"Set NotificationTargetARN to the SNS topic or SQS queue, or drop RoleARN", _pf_asglhtr_url) if {
	some name in resources_of_type("AWS::AutoScaling::LifecycleHook")
	not _pf_aslib_absent(name, "RoleARN")
	_pf_asglhtr_no_target(name)
}

_pf_asglhtr_no_target(name) if _pf_aslib_absent(name, "NotificationTargetARN")

_pf_asglhtr_no_target(name) if _pf_lit(name, "Properties.NotificationTargetARN") == ""

# Only an SNS topic or an SQS queue needs the role; a Lambda function takes none. The
# target has to be known to be one of the two: a literal, or a topic or queue of this
# template. An ARN that comes from a parameter, an import or another resource (a
# function alias) may be a function's. An empty string means no target.
_pf_asglhtr_role_target(name) if {
	t := _pf_lit(name, "Properties.NotificationTargetARN")
	t != ""
	not _pf_aslib_target_lambda(name)
}

_pf_asglhtr_role_target(name) if {
	t := resolve(name, "Properties.NotificationTargetARN")
	some type in ["AWS::SNS::Topic", "AWS::SQS::Queue"]
	t in resources_of_type(type)
}

violation contains make_diag_full("pf-asg-lh-target-role-mutual-required", "ERROR", name,
	"Properties.RoleARN",
	"NotificationTargetARN is set but RoleARN is not; the hook create fails with \"'RoleARN' parameter required when 'NotificationTargetARN' parameter is specified\"",
	"Set RoleARN to a role Auto Scaling can assume to publish to the target", _pf_asglhtr_url) if {
	some name in resources_of_type("AWS::AutoScaling::LifecycleHook")
	_pf_asglhtr_role_target(name)
	_pf_aslib_absent(name, "RoleARN")
}
