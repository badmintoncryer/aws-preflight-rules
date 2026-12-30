package cdk_preflight

import rego.v1

# スキーマはどちらも任意としている。
violation contains make_diag_full("pf-sagemaker-cluster-instance-type-exclusive", "ERROR", name,
	sprintf("Properties.InstanceGroups.%d.InstanceRequirements", [i]),
	"the instance group has both InstanceType and InstanceRequirements",
	"Keep only one of InstanceType and InstanceRequirements",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-sagemaker-cluster.html") if {
	some name in resources_of_type("AWS::SageMaker::Cluster")
	l := _pf_ll_raw(name, "Properties.InstanceGroups")
	is_array(l)
	some i, g in l
	_pf_doc_set(g, "InstanceType")
	_pf_doc_set(g, "InstanceRequirements")
}
