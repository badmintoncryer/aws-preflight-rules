package cdk_preflight

import rego.v1

_pf_elbsc_alb(name) if {
	props := input.resources[name].properties
	is_object(props)
	object.get(props, "Type", _pf_default("pf-elbv2-alb-subnet-count", "Type")) == "application"
}

# One subnet is enough on an Outpost and in a Local Zone. The template shows it
# when it makes the subnet.
_pf_elbsc_edge(name) if {
	some s in input.resources[name].properties.Subnets
	is_object(s)
	p := input.resources[s.__ref].properties
	_pf_elbsc_edge_subnet(p)
}

_pf_elbsc_edge_subnet(p) if object.get(p, "OutpostArn", "__pf_absent") != "__pf_absent"

_pf_elbsc_edge_subnet(p) if {
	z := object.get(p, "AvailabilityZone", null)
	is_string(z)
	regex.match("^[a-z]+(-[a-z]+)+-[0-9]+-[a-z0-9-]+-[0-9]+[a-z]$", z)
}

violation contains make_diag_full("pf-elbv2-alb-subnet-count", "ERROR", name,
	"Properties.Subnets",
	sprintf("The application load balancer lists %v subnet(s); ELB requires at least two in different AZs (\"At least two subnets in two different Availability Zones must be specified\")", [count(subs)]),
	"List two or more subnets from different Availability Zones",
	"https://docs.aws.amazon.com/elasticloadbalancing/latest/APIReference/API_CreateLoadBalancer.html") if {
	some name in resources_of_type("AWS::ElasticLoadBalancingV2::LoadBalancer")
	_pf_elbsc_alb(name)
	props := input.resources[name].properties
	is_object(props)
	subs := object.get(props, "Subnets", "__pf_absent")
	is_array(subs)
	count(subs) < 2
	not _pf_elbsc_edge(name)
}
