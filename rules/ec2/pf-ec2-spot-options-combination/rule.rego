package cdk_preflight

import rego.v1

_pf_ec2spot_is(name, k, v) if _pf_lit(name, sprintf("Properties.InstanceMarketOptions.SpotOptions.%s", [k])) == v

_pf_ec2spot_is(name, k, v) if {
	not _pf_raw_present(name, sprintf("Properties.InstanceMarketOptions.SpotOptions.%s", [k]))
	v == _pf_ec2spot_default(k)
}

_pf_ec2spot_default("InstanceInterruptionBehavior") := _pf_default("pf-ec2-spot-options-combination", "InstanceInterruptionBehavior")

_pf_ec2spot_default("SpotInstanceType") := _pf_default("pf-ec2-spot-options-combination", "SpotInstanceType")

violation contains make_diag_full("pf-ec2-spot-options-combination", "ERROR", name, "Properties.InstanceMarketOptions.SpotOptions.InstanceInterruptionBehavior",
	"InstanceInterruptionBehavior is terminate, which is also the default, on a persistent request; RunInstances fails with \"The terminate InstanceInterruptionBehavior is not supported when requestType is set to persistent\"",
	"Use stop or hibernate, or SpotInstanceType one-time", "https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_SpotMarketOptions.html") if {
	some name in resources_of_type("AWS::EC2::Instance")
	_pf_lit(name, "Properties.InstanceMarketOptions.SpotOptions.SpotInstanceType") == "persistent"
	_pf_ec2spot_is(name, "InstanceInterruptionBehavior", "terminate")
}

violation contains make_diag_full("pf-ec2-spot-options-combination", "ERROR", name, "Properties.InstanceMarketOptions.SpotOptions.ValidUntil",
	"ValidUntil is set on a one-time request, which is also the default; RunInstances fails with \"The parameter validUntil cannot be specified when the SpotRequestType is set to 'one-time'\"",
	"Drop ValidUntil, or use SpotInstanceType persistent", "https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_SpotMarketOptions.html") if {
	some name in resources_of_type("AWS::EC2::Instance")
	_pf_ec2spot_is(name, "SpotInstanceType", "one-time")
	v := _pf_lit(name, "Properties.InstanceMarketOptions.SpotOptions.ValidUntil")
	v != ""
}
