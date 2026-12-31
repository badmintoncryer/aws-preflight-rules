package cdk_preflight

import rego.v1

# Two raw property values that are certainly the same value when deployed. The
# preprocessed document keeps an intrinsic as a marker, and some markers drop the
# arguments: every Fn::Select of an unknown list reads {"__dynamic": "Select with
# unresolvable arguments"} whatever the index, so equal markers prove nothing there.
_pf_same_value(a, b) if {
	a == b
	_pf_names_its_value(a)
}

_pf_names_its_value(v) if is_string(v)

_pf_names_its_value(v) if is_number(v)

# Ref / Fn::GetAtt of a resource: the marker holds the logical ID and the attribute.
_pf_names_its_value(v) if is_string(object.get(v, "__ref", null))

_pf_names_its_value(v) if {
	d := object.get(v, "__dynamic", null)
	is_string(d)
	regex.match(`^(parameter \S+ value unknown$|cross-stack import: |dynamic reference: )`, d)
}

# Fn::Sub keeps its text but not its variable map, so only a text whose variables
# are all resources, parameters or pseudo parameters says which value it is.
_pf_names_its_value(v) if {
	d := object.get(v, "__dynamic", null)
	is_string(d)
	startswith(d, "Sub:")
	every x in regex.find_n(`\$\{[^}]*\}`, d, -1) {
		_pf_sub_var_known(split(trim_suffix(trim_prefix(x, "${"), "}"), ".")[0])
	}
}

_pf_sub_var_known(n) if startswith(n, "AWS::")

_pf_sub_var_known(n) if input.resources[n]

_pf_sub_var_known(n) if input.parameters[n]
