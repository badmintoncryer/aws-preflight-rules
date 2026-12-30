package cdk_preflight

import rego.v1

# Strategy を書かないと ROLLING で、そのときもどちらの設定も拒否される（default で実測）。
violation contains make_diag_full("pf-ecs-service-deployment-strategy-configuration", "ERROR", name,
	"Properties.DeploymentConfiguration.CanaryConfiguration",
	sprintf("CanaryConfiguration is set but Strategy is %s", [s]),
	"Set Strategy to CANARY, or remove CanaryConfiguration",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ecs-service.html") if {
	some name in resources_of_type("AWS::ECS::Service")
	d := _pf_doc(name, "Properties.DeploymentConfiguration")
	_pf_doc_set(d, "CanaryConfiguration")
	s := object.get(d, "Strategy", null)
	is_string(s)
	s != "CANARY"
}

violation contains make_diag_full("pf-ecs-service-deployment-strategy-configuration", "ERROR", name,
	"Properties.DeploymentConfiguration.LinearConfiguration",
	sprintf("LinearConfiguration is set but Strategy is %s", [s]),
	"Set Strategy to LINEAR, or remove LinearConfiguration",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ecs-service.html") if {
	some name in resources_of_type("AWS::ECS::Service")
	d := _pf_doc(name, "Properties.DeploymentConfiguration")
	_pf_doc_set(d, "LinearConfiguration")
	s := object.get(d, "Strategy", null)
	is_string(s)
	s != "LINEAR"
}

violation contains make_diag_full("pf-ecs-service-deployment-strategy-configuration", "ERROR", name,
	sprintf("Properties.DeploymentConfiguration.%s", [k]),
	sprintf("%s is set but there is no Strategy, so the service uses a rolling update", [k]),
	"Set Strategy to CANARY or LINEAR to match",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ecs-service.html") if {
	some name in resources_of_type("AWS::ECS::Service")
	d := _pf_doc(name, "Properties.DeploymentConfiguration")
	some k in ["CanaryConfiguration", "LinearConfiguration"]
	_pf_doc_set(d, k)
	_pf_doc_unset(d, "Strategy")
}
