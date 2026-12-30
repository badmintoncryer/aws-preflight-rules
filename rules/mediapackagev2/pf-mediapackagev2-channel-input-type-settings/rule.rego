package cdk_preflight

import rego.v1

# HLS のチャンネルは、MQCS の 2 つの設定が false なら通る（2026-12-30 実測）。InputType を書かないときの既定は測っていないので降りる。
violation contains make_diag_full("pf-mediapackagev2-channel-input-type-settings", "ERROR", name,
	"Properties.InputSwitchConfiguration.MQCSInputSwitching",
	"MQCSInputSwitching is true on an HLS channel; only CMAF input carries MQCS",
	"Set InputType to CMAF, or turn MQCSInputSwitching off",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-mediapackagev2-channel.html") if {
	some name in resources_of_type("AWS::MediaPackageV2::Channel")
	t := _pf_lit(name, "Properties.InputType")
	t == "HLS"
	_pf_lit(name, "Properties.InputSwitchConfiguration.MQCSInputSwitching") == true
}

violation contains make_diag_full("pf-mediapackagev2-channel-input-type-settings", "ERROR", name,
	"Properties.OutputHeaderConfiguration.PublishMQCS",
	"PublishMQCS is true on an HLS channel; only CMAF input carries MQCS",
	"Set InputType to CMAF, or turn PublishMQCS off",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-mediapackagev2-channel.html") if {
	some name in resources_of_type("AWS::MediaPackageV2::Channel")
	t := _pf_lit(name, "Properties.InputType")
	t == "HLS"
	_pf_lit(name, "Properties.OutputHeaderConfiguration.PublishMQCS") == true
}

violation contains make_diag_full("pf-mediapackagev2-channel-input-type-settings", "ERROR", name,
	"Properties.OutputLockingMode",
	"OutputLockingMode is set on an HLS channel",
	"Set InputType to CMAF, or remove OutputLockingMode",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-mediapackagev2-channel.html") if {
	some name in resources_of_type("AWS::MediaPackageV2::Channel")
	t := _pf_lit(name, "Properties.InputType")
	t == "HLS"
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "OutputLockingMode")
}

violation contains make_diag_full("pf-mediapackagev2-channel-input-type-settings", "ERROR", name,
	"Properties.MultiviewConfiguration",
	sprintf("MultiviewConfiguration is set on a channel with InputType %s", [t]),
	"Set InputType to MULTIVIEW, or remove MultiviewConfiguration",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-mediapackagev2-channel.html") if {
	some name in resources_of_type("AWS::MediaPackageV2::Channel")
	t := _pf_lit(name, "Properties.InputType")
	t in {"HLS", "CMAF"}
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "MultiviewConfiguration")
}

violation contains make_diag_full("pf-mediapackagev2-channel-input-type-settings", "ERROR", name,
	"Properties.MultiviewConfiguration",
	"InputType is MULTIVIEW but there is no MultiviewConfiguration",
	"Add MultiviewConfiguration",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-mediapackagev2-channel.html") if {
	some name in resources_of_type("AWS::MediaPackageV2::Channel")
	t := _pf_lit(name, "Properties.InputType")
	t == "MULTIVIEW"
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, "MultiviewConfiguration")
}

violation contains make_diag_full("pf-mediapackagev2-channel-input-type-settings", "ERROR", name,
	"Properties.InputSwitchConfiguration",
	"InputSwitchConfiguration is set on a MULTIVIEW channel",
	"Remove InputSwitchConfiguration",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-mediapackagev2-channel.html") if {
	some name in resources_of_type("AWS::MediaPackageV2::Channel")
	t := _pf_lit(name, "Properties.InputType")
	t == "MULTIVIEW"
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "InputSwitchConfiguration")
}
