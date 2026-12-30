package cdk_preflight

import rego.v1

# スキーマは ExecutionRole を任意としている。
violation contains make_diag_full("pf-imagebuilder-workflows-execution-role", "ERROR", name,
	"Properties.ExecutionRole",
	"Workflows is set without an ExecutionRole to run them",
	"Add ExecutionRole",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-imagebuilder-imagepipeline.html") if {
	some type in ["AWS::ImageBuilder::ImagePipeline", "AWS::ImageBuilder::Image"]
	some name in resources_of_type(type)
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "Workflows")
	_pf_doc_unset(p, "ExecutionRole")
}
