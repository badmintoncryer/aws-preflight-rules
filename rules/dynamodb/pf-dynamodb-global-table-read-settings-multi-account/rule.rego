package cdk_preflight

import rego.v1

# Read capacity is per replica; the table-level Read*ThroughputSettings only
# exist for a multi-account global table. Its replica table has
# GlobalTableSourceArn; its source table only has settings replication turned on
# in a Replicas entry, which is the condition the service's message names.
violation contains make_diag_full("pf-dynamodb-global-table-read-settings-multi-account", "ERROR", name,
	sprintf("Properties.%s", [prop]),
	sprintf("%s is set at the table level without GlobalTableSourceArn; read capacity belongs to each replica unless this is a multi-account global table", [prop]),
	"Move the read settings into the matching Replicas entry, or add GlobalTableSourceArn for a multi-account global table",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-dynamodb-globaltable.html") if {
	some name in resources_of_type("AWS::DynamoDB::GlobalTable")
	props := input.resources[name].properties
	is_object(props)
	some prop in ["ReadProvisionedThroughputSettings", "ReadOnDemandThroughputSettings"]
	object.get(props, prop, "__pf_absent") != "__pf_absent"
	# An empty ReadProvisionedThroughputSettings counts as absent; an empty ReadOnDemandThroughputSettings still fails the create (#573).
	not _pf_ddbgtrs_empty(prop, props[prop])
	object.get(props, "GlobalTableSourceArn", "__pf_absent") == "__pf_absent"
	not _pf_ddbgtrs_replicates_settings(name)
}

_pf_ddbgtrs_replicates_settings(name) if {
	some r in flatten_list(name, "Properties.Replicas")
	mode := _pf_oval(r.value, "GlobalTableSettingsReplicationMode")
	not mode in {"DISABLED", null}
}

_pf_ddbgtrs_empty("ReadProvisionedThroughputSettings", v) if v == {}
