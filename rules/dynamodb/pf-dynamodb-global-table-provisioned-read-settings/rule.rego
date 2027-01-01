package cdk_preflight

import rego.v1

# Read capacity belongs to each replica. A multi-account table takes it from elsewhere:
# the table level, or its source table.
violation contains make_diag_full("pf-dynamodb-global-table-provisioned-read-settings", "ERROR", name,
	sprintf("Properties.Replicas.%d.ReadProvisionedThroughputSettings", [r.index]),
	"BillingMode is PROVISIONED but the replica has no ReadProvisionedThroughputSettings; the create fails with \"You must specify ReadCapacityUnits or ReadCapacityAutoScalingSettings for each global table replica\"",
	"Add ReadProvisionedThroughputSettings (ReadCapacityUnits or ReadCapacityAutoScalingSettings) to the replica, or set BillingMode to PAY_PER_REQUEST",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-dynamodb-globaltable.html") if {
	some name in resources_of_type("AWS::DynamoDB::GlobalTable")
	_pf_lit(name, "Properties.BillingMode") == "PROVISIONED"
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, "GlobalTableSourceArn")
	_pf_doc_unset(p, "ReadProvisionedThroughputSettings")
	some r in flatten_list(name, "Properties.Replicas")
	_pf_doc_unset(r.value, "ReadProvisionedThroughputSettings")
	_pf_doc_unset(r.value, "GlobalTableSettingsReplicationMode")
}
