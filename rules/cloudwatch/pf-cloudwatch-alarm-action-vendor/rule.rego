package cdk_preflight

import rego.v1

# The set is the documented action list: EC2 (automate, and swf in the older
# form), SNS, Auto Scaling, Systems Manager OpsItems and Incidents, Lambda, and
# CloudWatch investigations (aiops).
# CloudWatch adds to it (aiops came later), so a vendor outside the set is a WARN.
_pf_cwav_vendors := {"automate", "sns", "autoscaling", "ssm", "ssm-incidents", "lambda", "swf", "aiops"}

violation contains make_diag_full("pf-cloudwatch-alarm-action-vendor", "WARN", name,
	sprintf("Properties.%s", [key]),
	sprintf("Alarm action ARN names the service '%s'; PutMetricAlarm fails with \"Unsupported AWS vendor %s\"", [vendor, vendor]),
	"Point alarm actions at an SNS topic, an Auto Scaling policy, an EC2 automate action, an SSM OpsItem or response plan, or a Lambda function",
	"https://docs.aws.amazon.com/AmazonCloudWatch/latest/APIReference/API_PutMetricAlarm.html") if {
	some name in resources_of_type("AWS::CloudWatch::Alarm")
	some key in _pf_cwlib_action_keys
	some item in flatten_list(name, sprintf("Properties.%s", [key]))
	parts := _pf_cwlib_arn(item.value)
	vendor := parts[2]
	not vendor in _pf_cwav_vendors
}
