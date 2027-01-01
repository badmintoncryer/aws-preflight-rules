package cdk_preflight

import rego.v1

# The CloudFormation handler prepares the flow after creating it and fails the
# resource on validation errors (measured 2026-09-06); a missing Input node is
# one of them, a second Input node is refused by CreateFlow itself.
# The nodes are out of sight when the definition is in S3, in a string that is only
# known at deploy time, or behind an Fn::If; that is not "no nodes".
_pf_bfin_unseen(name) if _pf_bedrocklib_has(_pf_bedrocklib_props(name), "DefinitionS3Location")

_pf_bfin_unseen(name) if _pf_unknown(name, "Properties.DefinitionString")

_pf_bfin_unseen(name) if not _pf_countable_list(name, "Properties.Definition.Nodes")

violation contains make_diag_full("pf-bedrock-flow-input-node", "ERROR", name,
	_pf_bedrocklib_flow_prop(name),
	sprintf("The flow defines %d Input nodes; it needs exactly one (PrepareFlow: \"The flow is missing a required Flow Input node\" / CreateFlow: \"max-number-flow-input-nodes is 1\")", [n]),
	"Define exactly one node of Type Input",
	"https://docs.aws.amazon.com/bedrock/latest/userguide/flows-nodes.html") if {
	some name in resources_of_type("AWS::Bedrock::Flow")
	not _pf_bfin_unseen(name)
	nodes := _pf_bedrocklib_flow_nodes(name)
	every x in nodes { _pf_is_lit(x.Type) }
	n := count([x | some x in nodes; x.Type == "Input"])
	n != 1
}
