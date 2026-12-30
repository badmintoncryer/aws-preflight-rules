package cdk_preflight

import rego.v1

# 拒否の文は何が悪いかを言わない（thumbnailConfiguration is invalid）。
violation contains make_diag_full("pf-ivs-recording-thumbnail-interval", "ERROR", name,
	"Properties.ThumbnailConfiguration.TargetIntervalSeconds",
	"RecordingMode is INTERVAL but there is no TargetIntervalSeconds",
	"Add TargetIntervalSeconds, 1 to 60",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ivs-recordingconfiguration.html") if {
	some name in resources_of_type("AWS::IVS::RecordingConfiguration")
	c := _pf_doc(name, "Properties.ThumbnailConfiguration")
	m := object.get(c, "RecordingMode", null)
	m == "INTERVAL"
	_pf_doc_unset(c, "TargetIntervalSeconds")
}

violation contains make_diag_full("pf-ivs-recording-thumbnail-interval", "ERROR", name,
	"Properties.ThumbnailConfiguration.TargetIntervalSeconds",
	"TargetIntervalSeconds is set but RecordingMode is DISABLED",
	"Remove TargetIntervalSeconds, or set RecordingMode to INTERVAL",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ivs-recordingconfiguration.html") if {
	some name in resources_of_type("AWS::IVS::RecordingConfiguration")
	c := _pf_doc(name, "Properties.ThumbnailConfiguration")
	m := object.get(c, "RecordingMode", null)
	m == "DISABLED"
	_pf_doc_set(c, "TargetIntervalSeconds")
}
