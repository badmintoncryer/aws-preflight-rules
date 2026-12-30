package cdk_preflight

import rego.v1

# 拒否の文は何が悪いかを言わない（renditionConfiguration is invalid）。
violation contains make_diag_full("pf-ivs-recording-rendition-selection", "ERROR", name,
	"Properties.RenditionConfiguration.Renditions",
	"RenditionSelection is CUSTOM but there are no Renditions",
	"List the Renditions to record",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ivs-recordingconfiguration.html") if {
	some name in resources_of_type("AWS::IVS::RecordingConfiguration")
	c := _pf_doc(name, "Properties.RenditionConfiguration")
	s := object.get(c, "RenditionSelection", null)
	s == "CUSTOM"
	_pf_doc_unset(c, "Renditions")
}

violation contains make_diag_full("pf-ivs-recording-rendition-selection", "ERROR", name,
	"Properties.RenditionConfiguration.Renditions",
	sprintf("Renditions is set but RenditionSelection is %s", [s]),
	"Remove Renditions, or set RenditionSelection to CUSTOM",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ivs-recordingconfiguration.html") if {
	some name in resources_of_type("AWS::IVS::RecordingConfiguration")
	c := _pf_doc(name, "Properties.RenditionConfiguration")
	s := object.get(c, "RenditionSelection", null)
	s in {"ALL", "NONE"}
	r := object.get(c, "Renditions", null)
	is_array(r)
	some x in r
	is_string(x)
}
