package cdk_preflight

import rego.v1

# 文書は「どちらか 1 つが必須」と言うが、どちらも無くても作れる（2026-12-30 実測）。両方あるときだけ拒否される。
violation contains make_diag_full("pf-imagebuilder-container-recipe-dockerfile-exclusive", "ERROR", name,
	"Properties.DockerfileTemplateUri",
	"the recipe has both DockerfileTemplateData and DockerfileTemplateUri",
	"Keep only one of the two",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-imagebuilder-containerrecipe.html") if {
	some name in resources_of_type("AWS::ImageBuilder::ContainerRecipe")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "DockerfileTemplateData")
	_pf_doc_set(p, "DockerfileTemplateUri")
}
