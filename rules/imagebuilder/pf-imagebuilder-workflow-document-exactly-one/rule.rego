package cdk_preflight

import rego.v1

# スキーマはどちらも任意としている。
violation contains make_diag_full("pf-imagebuilder-workflow-document-exactly-one", "ERROR", name,
	"Properties.Data",
	"the workflow has neither Data nor Uri",
	"Add Data with the workflow document, or Uri",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-imagebuilder-workflow.html") if {
	some name in resources_of_type("AWS::ImageBuilder::Workflow")
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, "Data")
	_pf_doc_unset(p, "Uri")
}

violation contains make_diag_full("pf-imagebuilder-workflow-document-exactly-one", "ERROR", name,
	"Properties.Uri",
	"the workflow has both Data and Uri",
	"Keep only one of Data and Uri",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-imagebuilder-workflow.html") if {
	some name in resources_of_type("AWS::ImageBuilder::Workflow")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "Data")
	_pf_doc_set(p, "Uri")
}
