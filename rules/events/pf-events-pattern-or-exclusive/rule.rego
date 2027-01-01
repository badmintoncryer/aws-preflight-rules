package cdk_preflight

import rego.v1

# With fewer than two branches, $or is not an operator but a field name, and
# EventBridge reads the object in it as a matcher: "Unrecognized match type
# <key>". Measured 2026-09-07, events:PutRule, us-east-1: $or alone (top level or
# nested) is accepted, one branch beside another key is not. Measured 2027-01-01:
# two branches beside another key are accepted, at the top level and nested.
violation contains make_diag_full("pf-events-pattern-or-exclusive", "ERROR", name,
	"Properties.EventPattern",
	sprintf("$or has one branch and stands beside %v; PutRule fails with \"Event pattern is not valid. Reason: Unrecognized match type <sibling key>\"", [sort(siblings)]),
	"Give $or at least two branches",
	"https://docs.aws.amazon.com/eventbridge/latest/userguide/eb-event-patterns-or-matching.html") if {
	some rt in ["AWS::Events::Rule", "AWS::Events::Archive"]
	some name in resources_of_type(rt)
	some n in _pf_evlib_nodes(_pf_evlib_pattern(name, "Properties.EventPattern"))
	branches := object.get(n, "$or", null)
	is_array(branches)
	_pf_countable_items(branches)
	count(branches) < 2
	siblings := {k | some k, v in n; k != "$or"}
	count(siblings) > 0
}
