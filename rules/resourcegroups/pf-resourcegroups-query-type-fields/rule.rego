package cdk_preflight

import rego.v1

# タグの問い合わせは TagFilters、スタックの問い合わせは StackIdentifier を使う。
violation contains make_diag_full("pf-resourcegroups-query-type-fields", "ERROR", name,
	"Properties.ResourceQuery.Query.StackIdentifier",
	"StackIdentifier is set in a TAG_FILTERS_1_0 query",
	"Use TagFilters, or set Type to CLOUDFORMATION_STACK_1_0",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-resourcegroups-group.html") if {
	some name in resources_of_type("AWS::ResourceGroups::Group")
	r := _pf_doc(name, "Properties.ResourceQuery")
	object.get(r, "Type", null) == "TAG_FILTERS_1_0"
	_pf_doc_set(object.get(r, "Query", null), "StackIdentifier")
}

violation contains make_diag_full("pf-resourcegroups-query-type-fields", "ERROR", name,
	"Properties.ResourceQuery.Query.TagFilters",
	"TagFilters is set in a CLOUDFORMATION_STACK_1_0 query",
	"Use StackIdentifier, or set Type to TAG_FILTERS_1_0",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-resourcegroups-group.html") if {
	some name in resources_of_type("AWS::ResourceGroups::Group")
	r := _pf_doc(name, "Properties.ResourceQuery")
	object.get(r, "Type", null) == "CLOUDFORMATION_STACK_1_0"
	_pf_doc_set(object.get(r, "Query", null), "TagFilters")
}
