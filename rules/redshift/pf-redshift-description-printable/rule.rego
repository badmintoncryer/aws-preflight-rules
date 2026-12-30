package cdk_preflight

import rego.v1

# Redshift は説明の Latin-1（U+00FF）より先の文字を「制御文字」として拒否する（2026-12-29 と 2026-12-30 に実測）。タブと改行は通る。
_pf_rsdescprint_paths := {
	"AWS::Redshift::ClusterParameterGroup": "Properties.Description",
	"AWS::Redshift::ClusterSubnetGroup": "Properties.Description",
	"AWS::Redshift::ScheduledAction": "Properties.ScheduledActionDescription",
	"AWS::Redshift::SnapshotSchedule": "Properties.ScheduleDescription",
}

violation contains make_diag_full("pf-redshift-description-printable", "ERROR", name,
	path,
	sprintf("%s '%s' is rejected: Redshift treats any character beyond Latin-1 as a non-printable control character", [trim_prefix(path, "Properties."), v]),
	"Write the description in printable ASCII or Latin-1 characters (0x20-0xFF); keep non-English text in a tag value instead",
	"https://docs.aws.amazon.com/redshift/latest/APIReference/API_CreateClusterParameterGroup.html") if {
	some type, path in _pf_rsdescprint_paths
	some name in resources_of_type(type)
	v := _pf_lit(name, path)
	is_string(v)
	not regex.match(`^[\t\n\r\x20-\xff]*$`, v)
}
