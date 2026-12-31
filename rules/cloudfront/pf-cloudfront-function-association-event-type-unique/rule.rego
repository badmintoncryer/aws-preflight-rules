package cdk_preflight

import rego.v1

_pf_cf_function_association_event_type_unique_fix := "Associate at most one function per event type"

_pf_cf_function_association_event_type_unique_url := "https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-properties-cloudfront-distribution-cachebehavior.html"

violation contains make_diag_full("pf-cloudfront-function-association-event-type-unique", "ERROR", name, b.path,
	sprintf("EventType %v is associated with more than one CloudFront Function", [k]),
	_pf_cf_function_association_event_type_unique_fix, _pf_cf_function_association_event_type_unique_url) if {
	some name in resources_of_type("AWS::CloudFront::Distribution")
	some b in _pf_cflib_behaviors(name)
	fa := object.get(b.value, "FunctionAssociations", null)
	is_array(fa)
	some i, a in fa
	k := _pf_oval(a, "EventType")
	is_string(k)
	some j, x in fa
	i < j
	_pf_oval(x, "EventType") == k

	# The same function listed twice for an event deploys, so only two different functions count.
	fn1 := _pf_oval(a, "FunctionARN")
	fn2 := _pf_oval(x, "FunctionARN")
	_pf_cf_faetu_known(fn1)
	_pf_cf_faetu_known(fn2)
	fn1 != fn2
}

_pf_cf_faetu_known(v) if is_string(v)

_pf_cf_faetu_known(v) if v.__ref
