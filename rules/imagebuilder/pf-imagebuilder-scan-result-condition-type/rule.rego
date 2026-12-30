package cdk_preflight

import rego.v1

# 結果で止められるのは、出来上がったイメージの検査だけ。
violation contains make_diag_full("pf-imagebuilder-scan-result-condition-type", "ERROR", name,
	"Properties.ImageScanningConfiguration.ScanResultCondition",
	"ScanResultCondition is set but ImageScanningTypes has no ON_DEMAND_AMI_CVE",
	"Add ON_DEMAND_AMI_CVE to ImageScanningTypes, or remove ScanResultCondition",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-imagebuilder-imagepipeline.html") if {
	some type in ["AWS::ImageBuilder::ImagePipeline", "AWS::ImageBuilder::Image"]
	some name in resources_of_type(type)
	p := _pf_doc(name, "Properties")
	c := object.get(p, "ImageScanningConfiguration", null)
	_pf_doc_set(c, "ScanResultCondition")
	t := object.get(c, "ImageScanningTypes", null)
	is_array(t)
	every x in t { is_string(x) }
	not "ON_DEMAND_AMI_CVE" in t
}
