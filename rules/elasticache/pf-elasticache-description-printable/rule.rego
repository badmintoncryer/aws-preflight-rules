package cdk_preflight

import rego.v1

# ElastiCache は説明の Latin-1（U+00FF）より先の文字を「制御文字」として拒否する（2026-12-29 と 2026-12-30 に実測）。タブと改行は通る。
_pf_ecdescprint_paths := {
	"AWS::ElastiCache::ParameterGroup": "Properties.Description",
	"AWS::ElastiCache::SubnetGroup": "Properties.Description",
	"AWS::ElastiCache::ReplicationGroup": "Properties.ReplicationGroupDescription",
	"AWS::ElastiCache::ServerlessCache": "Properties.Description",
	"AWS::ElastiCache::GlobalReplicationGroup": "Properties.GlobalReplicationGroupDescription",
}

violation contains make_diag_full("pf-elasticache-description-printable", "ERROR", name,
	path,
	sprintf("%s '%s' is rejected: ElastiCache treats any character beyond Latin-1 as a non-printable control character", [trim_prefix(path, "Properties."), v]),
	"Write the description in printable ASCII or Latin-1 characters (0x20-0xFF); keep non-English text in a tag value instead",
	"https://docs.aws.amazon.com/AmazonElastiCache/latest/APIReference/API_CreateCacheParameterGroup.html") if {
	some type, path in _pf_ecdescprint_paths
	some name in resources_of_type(type)
	v := _pf_lit(name, path)
	is_string(v)
	not regex.match(`^[\t\n\r\x20-\xff]*$`, v)
}
