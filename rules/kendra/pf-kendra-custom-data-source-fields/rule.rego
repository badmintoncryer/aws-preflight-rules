package cdk_preflight

import rego.v1

# CUSTOM は利用者のコードが文書を送り込むので、Kendra は何も読みに行かない。
violation contains make_diag_full("pf-kendra-custom-data-source-fields", "ERROR", name,
	"Properties.Schedule",
	"Schedule is set on a CUSTOM data source, which runs only on demand",
	"Remove Schedule",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-kendra-datasource.html") if {
	some name in resources_of_type("AWS::Kendra::DataSource")
	p := _pf_doc(name, "Properties")
	object.get(p, "Type", null) == "CUSTOM"
	_pf_doc_set(p, "Schedule")
}

violation contains make_diag_full("pf-kendra-custom-data-source-fields", "ERROR", name,
	"Properties.RoleArn",
	"RoleArn is set on a CUSTOM data source, which Kendra does not crawl",
	"Remove RoleArn",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-kendra-datasource.html") if {
	some name in resources_of_type("AWS::Kendra::DataSource")
	p := _pf_doc(name, "Properties")
	object.get(p, "Type", null) == "CUSTOM"
	_pf_doc_set(p, "RoleArn")
}
