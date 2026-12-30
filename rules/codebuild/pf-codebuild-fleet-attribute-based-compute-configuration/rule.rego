package cdk_preflight

import rego.v1

# スキーマは ComputeConfiguration を任意とし、環境との組み合わせも見ない。EC2 と Mac の 4 つの環境では、この計算タイプそのものが使えない。
violation contains make_diag_full("pf-codebuild-fleet-attribute-based-compute-configuration", "ERROR", name,
	"Properties.ComputeConfiguration",
	"ComputeType is ATTRIBUTE_BASED_COMPUTE but there is no ComputeConfiguration to say how much vCPU, memory and disk",
	"Add ComputeConfiguration with vCpu, memory or disk",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-codebuild-fleet.html") if {
	some name in resources_of_type("AWS::CodeBuild::Fleet")
	p := _pf_doc(name, "Properties")
	object.get(p, "ComputeType", null) == "ATTRIBUTE_BASED_COMPUTE"
	e := object.get(p, "EnvironmentType", null)
	is_string(e)
	not e in {"WINDOWS_EC2", "LINUX_EC2", "ARM_EC2", "MAC_ARM"}
	_pf_doc_unset(p, "ComputeConfiguration")
}

violation contains make_diag_full("pf-codebuild-fleet-attribute-based-compute-configuration", "ERROR", name,
	"Properties.ComputeType",
	sprintf("ComputeType is ATTRIBUTE_BASED_COMPUTE but EnvironmentType %s does not support it", [e]),
	"Pick a BUILD_* or CUSTOM_INSTANCE_TYPE compute type",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-codebuild-fleet.html") if {
	some name in resources_of_type("AWS::CodeBuild::Fleet")
	p := _pf_doc(name, "Properties")
	object.get(p, "ComputeType", null) == "ATTRIBUTE_BASED_COMPUTE"
	e := object.get(p, "EnvironmentType", null)
	e in {"WINDOWS_EC2", "LINUX_EC2", "ARM_EC2", "MAC_ARM"}
}
