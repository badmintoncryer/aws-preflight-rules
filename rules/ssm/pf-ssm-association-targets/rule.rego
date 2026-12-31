package cdk_preflight

import rego.v1

_pf_ssmat_url := "https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_CreateAssociation.html"

_pf_ssmat_fix := "Add Targets such as [{Key: tag:Env, Values: [prod]}] or [{Key: InstanceIds, Values: [\"*\"]}]"

_pf_ssmat_props(name) := props if {
	props := input.resources[name].properties
	is_object(props)
}

_pf_ssmat_targets(name) := t if {
	t := object.get(_pf_ssmat_props(name), "Targets", null)
	is_array(t)
	_pf_unconditional_items(t)
	count(t) > 0
}

# Only a document that runs on nodes needs a target. An Automation runbook runs without one,
# so the rule needs to know the kind: a Command document of this template, or one of the
# Amazon-owned documents below. Any other name may be a runbook, and the rule stays silent.
_pf_ssmat_node_docs := {
	"AWS-ConfigureAWSPackage", "AWS-GatherSoftwareInventory", "AWS-RunPatchBaseline",
	"AWS-RunPowerShellScript", "AWS-RunRemoteScript", "AWS-RunShellScript", "AWS-UpdateSSMAgent",
}

_pf_ssmat_runs_on_nodes(name) if resolve(name, "Properties.Name") in _pf_ssmat_node_docs

_pf_ssmat_runs_on_nodes(name) if _pf_ssmat_doctype(name) == "Command"

_pf_ssmat_doctype(name) := t if {
	d := resolve(name, "Properties.Name")
	d in resources_of_type("AWS::SSM::Document")
	t := resolve(d, "Properties.DocumentType")
}

_pf_ssmat_no_target(name) if {
	props := _pf_ssmat_props(name)
	object.get(props, "InstanceId", "__pf_absent") == "__pf_absent"
	# a reference or an Fn::If in place of the list may still hold targets
	object.get(props, "Targets", null) in [null, []]
}

violation contains make_diag_full("pf-ssm-association-targets", "ERROR", name,
	"Properties.Targets",
	"neither InstanceId nor Targets is set; CreateAssociation fails with \"Instance ID or targets must be specified\"",
	_pf_ssmat_fix, _pf_ssmat_url) if {
	some name in resources_of_type("AWS::SSM::Association")
	_pf_ssmat_no_target(name)
	_pf_ssmat_runs_on_nodes(name)
}

violation contains make_diag_full("pf-ssm-association-targets", "ERROR", name,
	"Properties.AutomationTargetParameterName",
	"AutomationTargetParameterName is set but Targets is not; CreateAssociation fails with \"Must specify both Automation Target Parameter Name and Targets\"",
	"Add Targets, or drop AutomationTargetParameterName to run the runbook once without targets", _pf_ssmat_url) if {
	some name in resources_of_type("AWS::SSM::Association")
	_pf_ssmat_no_target(name)
	_pf_ssmat_doctype(name) == "Automation"
	object.get(_pf_ssmat_props(name), "AutomationTargetParameterName", "__pf_absent") != "__pf_absent"
}

# ParameterValues is not in the message, but an Automation association takes it.
_pf_ssmat_key_ok(k) if k in ["ParameterValues", "aws:NoOpAutomationTag", "tag-key"]

_pf_ssmat_key_ok(k) if lower(k) == "instanceids"

_pf_ssmat_key_ok(k) if lower(k) == "resource-groups:name"

_pf_ssmat_key_ok(k) if startswith(k, "tag:")

violation contains make_diag_full("pf-ssm-association-targets", "ERROR", name,
	sprintf("Properties.Targets.%d.Key", [i]),
	sprintf("target key '%s' is not supported; CreateAssociation fails with \"Unsupported target key: %s, can either be InstanceIds, aws:NoOpAutomationTag, resource-groups:name, tag-key or start with tag:\"", [k, k]),
	_pf_ssmat_fix, _pf_ssmat_url) if {
	some name in resources_of_type("AWS::SSM::Association")
	some i, _ in _pf_ssmat_targets(name)
	k := resolve(name, sprintf("Properties.Targets.%d.Key", [i]))
	is_string(k)
	not input.resources[k]
	not _pf_ssmat_key_ok(k)
}

violation contains make_diag_full("pf-ssm-association-targets", "ERROR", name,
	sprintf("Properties.Targets.%d.Values", [i]),
	"target Values contain an empty string (or nothing); CreateAssociation fails with \"Tag or InstanceIds values cannot contain null or empty string.\"",
	_pf_ssmat_fix, _pf_ssmat_url) if {
	some name in resources_of_type("AWS::SSM::Association")
	some i, _ in _pf_ssmat_targets(name)
	vals := flatten_list(name, sprintf("Properties.Targets.%d.Values", [i]))
	some e in vals
	e.value == ""
}

violation contains make_diag_full("pf-ssm-association-targets", "ERROR", name,
	sprintf("Properties.Targets.%d.Values", [i]),
	sprintf("'%s' is not an instance id (i-... / mi-... / *); CreateAssociation fails with \"Invalid InstanceId format: %s\"", [v, v]),
	_pf_ssmat_fix, _pf_ssmat_url) if {
	some name in resources_of_type("AWS::SSM::Association")
	some i, _ in _pf_ssmat_targets(name)
	resolve(name, sprintf("Properties.Targets.%d.Key", [i])) == "InstanceIds"
	some e in flatten_list(name, sprintf("Properties.Targets.%d.Values", [i]))
	v := e.value
	is_string(v)
	not regex.match("^(\\*|i-[0-9a-f]{8,17}|mi-[0-9a-f]{17})$", v)
}
