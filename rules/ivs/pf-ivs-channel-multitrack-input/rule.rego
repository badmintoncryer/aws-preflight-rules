package cdk_preflight

import rego.v1

# Policy と MaximumResolution も必須と文書にあるが、無くても作れる（2026-12-30 実測）ので見ない。
violation contains make_diag_full("pf-ivs-channel-multitrack-input", "ERROR", name,
	"Properties.ContainerFormat",
	sprintf("multitrack input is enabled but ContainerFormat is %s", [f]),
	"Set ContainerFormat to FRAGMENTED_MP4",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ivs-channel.html") if {
	some name in resources_of_type("AWS::IVS::Channel")
	_pf_lit(name, "Properties.MultitrackInputConfiguration.Enabled") == true
	f := _pf_lit(name, "Properties.ContainerFormat")
	f != "FRAGMENTED_MP4"
}

violation contains make_diag_full("pf-ivs-channel-multitrack-input", "ERROR", name,
	"Properties.ContainerFormat",
	"multitrack input is enabled but there is no ContainerFormat, and the default TS does not support it",
	"Set ContainerFormat to FRAGMENTED_MP4",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ivs-channel.html") if {
	some name in resources_of_type("AWS::IVS::Channel")
	_pf_lit(name, "Properties.MultitrackInputConfiguration.Enabled") == true
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, "ContainerFormat")
}

violation contains make_diag_full("pf-ivs-channel-multitrack-input", "ERROR", name,
	"Properties.Type",
	sprintf("multitrack input is enabled on a %s channel", [t]),
	"Set Type to STANDARD, or turn multitrack input off",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ivs-channel.html") if {
	some name in resources_of_type("AWS::IVS::Channel")
	_pf_lit(name, "Properties.MultitrackInputConfiguration.Enabled") == true
	t := _pf_lit(name, "Properties.Type")
	t in {"BASIC", "ADVANCED_SD", "ADVANCED_HD"}
}
