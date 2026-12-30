package cdk_preflight

import rego.v1

# DocumentDB は説明の Latin-1（U+00FF）より先の文字を「制御文字」として拒否する（2026-12-29 と 2026-12-30 に実測）。タブと改行も拒否する。
_pf_docdbdescprint_paths := {
	"AWS::DocDB::DBClusterParameterGroup": "Properties.Description",
	"AWS::DocDB::DBSubnetGroup": "Properties.DBSubnetGroupDescription",
}

violation contains make_diag_full("pf-docdb-description-printable", "ERROR", name,
	path,
	sprintf("%s '%s' is rejected: DocumentDB treats any character beyond Latin-1 as a non-printable control character", [trim_prefix(path, "Properties."), v]),
	"Write the description in printable ASCII or Latin-1 characters (0x20-0xFF); keep non-English text in a tag value instead",
	"https://docs.aws.amazon.com/documentdb/latest/developerguide/API_CreateDBClusterParameterGroup.html") if {
	some type, path in _pf_docdbdescprint_paths
	some name in resources_of_type(type)
	v := _pf_lit(name, path)
	is_string(v)
	not regex.match(`^[\x20-\xff]*$`, v)
}
