package cdk_preflight

import rego.v1

# RoleArn は AWS-IoT-FleetWise の名前空間で使う。
violation contains make_diag_full("pf-iot-command-role-namespace", "ERROR", name,
	"Properties.RoleArn",
	"RoleArn is set on a command in the AWS-IoT namespace",
	"Remove RoleArn",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-iot-command.html") if {
	some name in resources_of_type("AWS::IoT::Command")
	p := _pf_doc(name, "Properties")
	object.get(p, "Namespace", null) == "AWS-IoT"
	_pf_doc_set(p, "RoleArn")
}
