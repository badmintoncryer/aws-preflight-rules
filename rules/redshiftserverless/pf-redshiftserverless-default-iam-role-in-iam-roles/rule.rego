package cdk_preflight

import rego.v1

# resolve() turns a Ref / GetAtt into the target's logical id and leaves a literal ARN
# as is, so both sides are compared in the same currency only when they are of the same
# kind: two logical ids of resources in this template, or two literal ARNs. A mixed or
# unresolvable list (Fn::Sub over a resource, a Ref to a list parameter) cannot be judged.
_pf_rssdir_lit(v) if {
	is_string(v)
	startswith(v, "arn:")
}

_pf_rssdir_ref(v) if {
	is_string(v)
	input.resources[v]
}

_pf_rssdir_known(v) if _pf_rssdir_lit(v)

_pf_rssdir_known(v) if _pf_rssdir_ref(v)

# What the engine writes for a pseudo parameter it has no value for: the stack name
# always, the account and the Region when the environment is not known. An ARN that
# holds one and an ARN that does not can still be the same role.
_pf_rssdir_placeholder contains "teststack"

_pf_rssdir_placeholder contains "123456789012" if not data.cdk_preflight.deploy_account

_pf_rssdir_placeholder contains "us-east-1" if not data.cdk_preflight.deploy_region

_pf_rssdir_placeholder_apart(a, b) if {
	some p in _pf_rssdir_placeholder
	contains(a, p) != contains(b, p)
}

_pf_rssdir_comparable(a, b) if {
	_pf_rssdir_lit(a)
	_pf_rssdir_lit(b)
	not _pf_rssdir_placeholder_apart(a, b)
}

# Two logical ids are two roles only when both are roles: an attribute of another
# resource (the Value of an SSM parameter) can hold the ARN of the role in the list.
_pf_rssdir_comparable(a, b) if {
	a in resources_of_type("AWS::IAM::Role")
	b in resources_of_type("AWS::IAM::Role")
}

# The raw IamRoles list; an absent list reads as empty, which the service rejects too
# ("The IAM roles list isnt specified").
_pf_rssdir_arr(name) := object.get(_pf_rsslib_props(name), "IamRoles", [])

# Namespaces whose IamRoles the rule cannot compare with the default role.
_pf_rssdir_odd contains name if {
	some name in resources_of_type("AWS::RedshiftServerless::Namespace")
	not is_array(_pf_rssdir_arr(name))
}

_pf_rssdir_odd contains name if {
	some name in resources_of_type("AWS::RedshiftServerless::Namespace")
	arr := _pf_rssdir_arr(name)
	is_array(arr)
	d := resolve(name, "Properties.DefaultIamRoleArn")
	some i, _ in arr
	not _pf_rssdir_comparable(d, resolve(name, sprintf("Properties.IamRoles.%d", [i])))
}

# [namespace, resolved role] for every entry of IamRoles.
_pf_rssdir_role contains [name, r] if {
	some name in resources_of_type("AWS::RedshiftServerless::Namespace")
	arr := _pf_rssdir_arr(name)
	is_array(arr)
	some i, _ in arr
	r := resolve(name, sprintf("Properties.IamRoles.%d", [i]))
	is_string(r)
}

violation contains make_diag_full("pf-redshiftserverless-default-iam-role-in-iam-roles", "ERROR", name,
	"Properties.DefaultIamRoleArn",
	sprintf("DefaultIamRoleArn %v is not listed in IamRoles %v; CreateNamespace fails with \"Invalid default IAM Role ... The IAM roles list isnt specified or it doesnt contain a default IAM Role\"", [d, roles]),
	"Add the default role to IamRoles as well (IamRoles must contain every role the namespace uses, the default included)",
	"https://docs.aws.amazon.com/redshift-serverless/latest/APIReference/API_CreateNamespace.html") if {
	some name in resources_of_type("AWS::RedshiftServerless::Namespace")
	d := resolve(name, "Properties.DefaultIamRoleArn")
	_pf_rssdir_known(d)
	not _pf_rssdir_odd[name]
	not _pf_rssdir_role[[name, d]]
	roles := [r | _pf_rssdir_role[[name, r]]]
}
