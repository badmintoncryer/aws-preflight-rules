package cdk_preflight

import rego.v1

# An AWS managed key named by alias: "alias/aws/<svc>" or its alias ARN. Key IDs
# and key ARNs of the same key are not recognizable from the template.
_pf_amk_alias(k, svc) if k == sprintf("alias/aws/%s", [svc])

_pf_amk_alias(k, svc) if {
	startswith(k, "arn:")
	endswith(k, sprintf(":alias/aws/%s", [svc]))
}

# --- key policies: does a statement allow a service principal? ---------------
# "No statement allows it" is proven only by statements that can be read. An
# intrinsic in place of the policy, the statement list, a statement, its Effect,
# its principal or its action could be the very grant that seems to be missing.
_pf_kpol_may_allow(k, svc) if count(_pf_kpol_grants(k, svc)) > 0

_pf_kpol_may_allow(k, _) if _pf_kpol_unreadable(k)

_pf_kpol_may_allow_action(k, svc, actions) if {
	some st in _pf_kpol_grants(k, svc)
	_pf_kpol_may_have(st, "Action", actions)
}

_pf_kpol_may_allow_action(k, _, _) if _pf_kpol_unreadable(k)

_pf_kpol(k) := object.get(input.resources[k], ["properties", "KeyPolicy"], null)

_pf_kpol_unreadable(k) if {
	pol := _pf_kpol(k)
	pol != null
	not is_object(pol)
}

_pf_kpol_unreadable(k) if _pf_ll_marker(_pf_kpol(k))

_pf_kpol_unreadable(k) if _pf_ll_marker(object.get(_pf_kpol(k), "Statement", null))

_pf_kpol_stmts(k) := s if {
	s := object.get(_pf_kpol(k), "Statement", null)
	is_array(s)
}

# One statement may stand without a list.
_pf_kpol_stmts(k) := [s] if {
	s := object.get(_pf_kpol(k), "Statement", null)
	is_object(s)
}

_pf_kpol_grants(k, svc) := [st |
	some st in _pf_kpol_stmts(k)
	_pf_kpol_may_grant(st, svc)
]

_pf_kpol_may_grant(st, _) if _pf_ll_marker(st)

_pf_kpol_may_grant(st, svc) if {
	_pf_kpol_may_have(st, "Effect", {"Allow"})
	_pf_kpol_may_have(object.get(st, "Principal", null), "Service", {svc})
}

# Key f of o, a value or a list of them, holds one of vals or something unreadable.
_pf_kpol_may_have(o, _, _) if _pf_ll_marker(o)

_pf_kpol_may_have(o, f, vals) if object.get(o, f, null) in vals

_pf_kpol_may_have(o, f, _) if _pf_ll_marker(object.get(o, f, null))

_pf_kpol_may_have(o, f, vals) if {
	l := object.get(o, f, null)
	is_array(l)
	some v in l
	_pf_kpol_item_may_be(v, vals)
}

_pf_kpol_item_may_be(v, vals) if v in vals

_pf_kpol_item_may_be(v, _) if _pf_ll_marker(v)
