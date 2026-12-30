package cdk_preflight

import rego.v1

# スキーマは SecurityGroupIds を任意としている。
violation contains make_diag_full("pf-imagebuilder-infrastructure-subnet-security-groups", "ERROR", name,
	"Properties.SecurityGroupIds",
	"SubnetId is set without SecurityGroupIds",
	"Add SecurityGroupIds with a group of the same VPC",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-imagebuilder-infrastructureconfiguration.html") if {
	some name in resources_of_type("AWS::ImageBuilder::InfrastructureConfiguration")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "SubnetId")
	_pf_doc_unset(p, "SecurityGroupIds")
}
