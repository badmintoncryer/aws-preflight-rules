package cdk_preflight

import rego.v1

# スキーマはどちらも任意としている。
violation contains make_diag_full("pf-greengrassv2-component-source-exactly-one", "ERROR", name,
	"Properties.InlineRecipe",
	"the component version has neither InlineRecipe nor LambdaFunction",
	"Add InlineRecipe or LambdaFunction",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-greengrassv2-componentversion.html") if {
	some name in resources_of_type("AWS::GreengrassV2::ComponentVersion")
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, "InlineRecipe")
	_pf_doc_unset(p, "LambdaFunction")
}

violation contains make_diag_full("pf-greengrassv2-component-source-exactly-one", "ERROR", name,
	"Properties.LambdaFunction",
	"the component version has both InlineRecipe and LambdaFunction",
	"Keep only one of InlineRecipe and LambdaFunction",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-greengrassv2-componentversion.html") if {
	some name in resources_of_type("AWS::GreengrassV2::ComponentVersion")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "InlineRecipe")
	_pf_doc_set(p, "LambdaFunction")
}
