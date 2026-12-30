package cdk_preflight

import rego.v1

# オンデマンドの環境では BUILD_* の大きさから選ぶ。
violation contains make_diag_full("pf-codebuild-attribute-based-compute-needs-fleet", "ERROR", name,
	"Properties.Environment.ComputeType",
	"ComputeType is ATTRIBUTE_BASED_COMPUTE but the environment has no Fleet; on-demand builds cannot use it",
	"Set Environment.Fleet, or pick a BUILD_* compute type",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-codebuild-project.html") if {
	some name in resources_of_type("AWS::CodeBuild::Project")
	e := _pf_doc(name, "Properties.Environment")
	object.get(e, "ComputeType", null) == "ATTRIBUTE_BASED_COMPUTE"
	_pf_doc_unset(e, "Fleet")
}
