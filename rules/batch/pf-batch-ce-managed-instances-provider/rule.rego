package cdk_preflight

import rego.v1

# ネットワークは ManagedInstancesProvider の中に書くので、外側の Subnets と SecurityGroupIds は書けない。文書は「ほかの型では書けない」とも言うが、EC2 と FARGATE に書いても作れる（2026-12-30 実測）ので見ない。
violation contains make_diag_full("pf-batch-ce-managed-instances-provider", "ERROR", name,
	"Properties.ComputeResources.ManagedInstancesProvider",
	"Type is ECS_MANAGED_INSTANCES but there is no ManagedInstancesProvider",
	"Add ManagedInstancesProvider",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-batch-computeenvironment.html") if {
	some name in resources_of_type("AWS::Batch::ComputeEnvironment")
	c := _pf_doc(name, "Properties.ComputeResources")
	t := object.get(c, "Type", null)
	t == "ECS_MANAGED_INSTANCES"
	_pf_doc_unset(c, "ManagedInstancesProvider")
}

violation contains make_diag_full("pf-batch-ce-managed-instances-provider", "ERROR", name,
	sprintf("Properties.ComputeResources.%s", [k]),
	sprintf("%s is set for ECS_MANAGED_INSTANCES; the network goes in ManagedInstancesProvider.InstanceLaunchTemplate.NetworkConfiguration", [k]),
	"Move it into NetworkConfiguration",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-batch-computeenvironment.html") if {
	some name in resources_of_type("AWS::Batch::ComputeEnvironment")
	c := _pf_doc(name, "Properties.ComputeResources")
	t := object.get(c, "Type", null)
	t == "ECS_MANAGED_INSTANCES"
	some k in ["Subnets", "SecurityGroupIds"]
	_pf_doc_set(c, k)
}
