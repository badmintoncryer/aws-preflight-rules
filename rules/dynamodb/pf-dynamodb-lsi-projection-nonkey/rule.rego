package cdk_preflight

import rego.v1

_pf_ddblpn_url := "https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-properties-dynamodb-table-projection.html"

# The local indexes of AWS::DynamoDB::Table. pf-dynamodb-gsi-projection-nonkey has the global ones.
_pf_ddblpn contains [name, l.index, iname, proj, kind] if {
	some name in resources_of_type("AWS::DynamoDB::Table")
	some l in flatten_list(name, "Properties.LocalSecondaryIndexes")
	proj := object.get(l.value, "Projection", null)
	is_object(proj)
	kind := object.get(proj, "ProjectionType", null)
	is_string(kind)
	iname := object.get(l.value, "IndexName", "<unnamed>")
}

violation contains make_diag_full("pf-dynamodb-lsi-projection-nonkey", "ERROR", name,
	sprintf("Properties.LocalSecondaryIndexes.%d.Projection", [i]),
	sprintf("LSI '%v' uses ProjectionType INCLUDE without NonKeyAttributes; CreateTable fails with \"ProjectionType is INCLUDE, but NonKeyAttributes is not specified\"", [iname]),
	"List the projected attributes in NonKeyAttributes, or switch ProjectionType to ALL or KEYS_ONLY", _pf_ddblpn_url) if {
	some [name, i, iname, proj, kind] in _pf_ddblpn
	kind == "INCLUDE"
	_pf_doc_unset(proj, "NonKeyAttributes")
}

violation contains make_diag_full("pf-dynamodb-lsi-projection-nonkey", "ERROR", name,
	sprintf("Properties.LocalSecondaryIndexes.%d.Projection", [i]),
	sprintf("LSI '%v' combines ProjectionType %s with NonKeyAttributes; CreateTable fails with \"ProjectionType is %s, but NonKeyAttributes is specified\"", [iname, kind, kind]),
	"Drop NonKeyAttributes, or switch ProjectionType to INCLUDE", _pf_ddblpn_url) if {
	some [name, i, iname, proj, kind] in _pf_ddblpn
	kind in {"ALL", "KEYS_ONLY"}

	# An empty list may count as none, and so may a list that only the deploy knows.
	attrs := object.get(proj, "NonKeyAttributes", null)
	is_array(attrs)
	_pf_unconditional_items(attrs)
	count(attrs) > 0
}
