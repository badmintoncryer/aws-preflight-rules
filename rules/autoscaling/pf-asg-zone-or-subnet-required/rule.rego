package cdk_preflight

import rego.v1

# Placement must come from somewhere. Absence is proven against the
# preprocessed document (see AGENTS.md).
_pf_asgzsr_absent(name, key) if {
	props := input.resources[name].properties
	is_object(props)
	object.get(props, key, "__pf_absent") == "__pf_absent"
}

# The launch template can name the subnet instead, in its network interfaces. The rule speaks
# only when it can see that nothing does: a launch template of this stack without network
# interfaces, or a launch configuration, which has no subnet. A launch template from elsewhere
# or an InstanceId may bring one.
_pf_asgzsr_no_subnet(name) if not _pf_asgzsr_absent(name, "LaunchConfigurationName")

_pf_asgzsr_no_subnet(name) if {
	lt := resolve(name, "Properties.LaunchTemplate.LaunchTemplateId")
	_pf_asgzsr_plain_template(lt)
}

_pf_asgzsr_no_subnet(name) if {
	lt := resolve(name, "Properties.MixedInstancesPolicy.LaunchTemplate.LaunchTemplateSpecification.LaunchTemplateId")
	_pf_asgzsr_plain_template(lt)
	_pf_asgzsr_absent(name, "LaunchTemplate")
	overrides := object.get(input.resources[name].properties.MixedInstancesPolicy.LaunchTemplate, "Overrides", [])
	is_array(overrides)
	not _pf_asgzsr_other_template(overrides)
}

_pf_asgzsr_other_template(overrides) if {
	some o in overrides
	not _pf_asgzsr_plain_override(o)
}

_pf_asgzsr_plain_override(o) if {
	is_object(o)
	not _pf_marker(o)
	object.get(o, "LaunchTemplateSpecification", "__pf_absent") == "__pf_absent"
}

_pf_asgzsr_plain_template(lt) if {
	lt in resources_of_type("AWS::EC2::LaunchTemplate")
	data_ := input.resources[lt].properties.LaunchTemplateData
	is_object(data_)
	not _pf_marker(data_)
	object.get(data_, "NetworkInterfaces", "__pf_absent") == "__pf_absent"
}

violation contains make_diag_full("pf-asg-zone-or-subnet-required", "ERROR", name,
	"Properties.VPCZoneIdentifier",
	"Neither AvailabilityZones, AvailabilityZoneIds, nor VPCZoneIdentifier is set, and the launch template names no subnet; the group create fails with \"You must specify 1 of either AvailabilityZones, AvailabilityZoneIds, or Subnets\"",
	"Set VPCZoneIdentifier with the target subnets (or AvailabilityZones)",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-autoscaling-autoscalinggroup.html") if {
	some name in resources_of_type("AWS::AutoScaling::AutoScalingGroup")
	_pf_asgzsr_absent(name, "AvailabilityZones")
	_pf_asgzsr_absent(name, "AvailabilityZoneIds")
	_pf_asgzsr_absent(name, "VPCZoneIdentifier")
	_pf_asgzsr_absent(name, "InstanceId")
	_pf_asgzsr_no_subnet(name)
}
