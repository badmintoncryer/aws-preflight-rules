package cdk_preflight

import rego.v1

# スキーマはどちらも任意としている。
violation contains make_diag_full("pf-resourcegroups-query-configuration-exclusive", "ERROR", name,
	"Properties.Configuration",
	"the group has both ResourceQuery and Configuration",
	"Keep only one of ResourceQuery and Configuration",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-resourcegroups-group.html") if {
	some name in resources_of_type("AWS::ResourceGroups::Group")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "ResourceQuery")
	_pf_doc_set(p, "Configuration")
}
