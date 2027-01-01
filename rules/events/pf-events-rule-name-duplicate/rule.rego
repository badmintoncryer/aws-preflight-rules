package cdk_preflight

import rego.v1

# Two rules in one template cannot claim the same name: the second create
# fails because the rule already exists. Only explicit names collide — a rule
# without Name gets a generated one, and each event bus has names of its own. Measured 2026-09-07 (bench, us-east-1).
# The bus a rule is on, by name or by the logical id of a bus in this template.
# Undefined, and so equal to no other, when it is only known at deploy time.
_pf_evrnd_bus(name) := "default" if object.get(input.resources[name].properties, "EventBusName", null) in {null, ""}

_pf_evrnd_bus(name) := b if {
	v := resolve(name, "Properties.EventBusName")
	is_string(v)
	v != ""
	parts := split(v, "/")
	b := parts[count(parts) - 1]
}

violation contains make_diag_full("pf-events-rule-name-duplicate", "ERROR", name,
	"Properties.Name",
	sprintf("Rule name '%s' is used by more than one rule on the same event bus in this template; the second create fails because the rule already exists", [n]),
	"Give each rule its own Name, or leave Name unset and let CloudFormation generate one",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-resource-events-rule.html") if {
	some name in resources_of_type("AWS::Events::Rule")
	n := resolve(name, "Properties.Name")
	is_string(n)
	bus := _pf_evrnd_bus(name)
	names := [x |
		some other in resources_of_type("AWS::Events::Rule")
		x := resolve(other, "Properties.Name")
		is_string(x)
		_pf_evrnd_bus(other) == bus
	]
	count([x | some x in names; x == n]) > 1
}
