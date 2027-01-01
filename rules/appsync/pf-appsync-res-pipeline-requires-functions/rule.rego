package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-appsync-res-pipeline-requires-functions", "ERROR", name,
	"Properties.PipelineConfig",
	"Kind is PIPELINE but there is no PipelineConfig; the resolver create fails",
	"Add a PipelineConfig with the function ids, or use Kind: UNIT",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-appsync-resolver.html") if {
	some name in resources_of_type("AWS::AppSync::Resolver")
	resolve(name, "Properties.Kind") == "PIPELINE"

	# An empty PipelineConfig, or an empty list in it, is accepted.
	object.get(input.resources[name].properties, "PipelineConfig", null) == null
}
