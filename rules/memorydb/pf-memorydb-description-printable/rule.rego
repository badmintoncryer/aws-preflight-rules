package cdk_preflight

import rego.v1

# MemoryDB は説明の Latin-1（U+00FF）より先の文字を「制御文字」として拒否する（2026-12-29 と 2026-12-30 に実測）。タブと改行は通る。
_pf_mdbdescprint_paths := {
	"AWS::MemoryDB::ParameterGroup": "Properties.Description",
	"AWS::MemoryDB::SubnetGroup": "Properties.Description",
	"AWS::MemoryDB::Cluster": "Properties.Description",
	"AWS::MemoryDB::MultiRegionCluster": "Properties.Description",
}

violation contains make_diag_full("pf-memorydb-description-printable", "ERROR", name,
	path,
	sprintf("%s '%s' is rejected: MemoryDB treats any character beyond Latin-1 as a non-printable control character", [trim_prefix(path, "Properties."), v]),
	"Write the description in printable ASCII or Latin-1 characters (0x20-0xFF); keep non-English text in a tag value instead",
	"https://docs.aws.amazon.com/memorydb/latest/APIReference/API_CreateParameterGroup.html") if {
	some type, path in _pf_mdbdescprint_paths
	some name in resources_of_type(type)
	v := _pf_lit(name, path)
	is_string(v)
	not regex.match(`^[\t\n\r\x20-\xff]*$`, v)
}
