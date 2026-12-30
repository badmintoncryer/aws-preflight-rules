package cdk_preflight

import rego.v1

# SyncToDestination は、昔からある BucketName などの直書きでもよい。
violation contains make_diag_full("pf-ssm-resource-data-sync-type-fields", "ERROR", name,
	"Properties.SyncSource",
	"SyncType is SyncFromSource but there is no SyncSource",
	"Add SyncSource",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ssm-resourcedatasync.html") if {
	some name in resources_of_type("AWS::SSM::ResourceDataSync")
	p := _pf_doc(name, "Properties")
	object.get(p, "SyncType", null) == "SyncFromSource"
	_pf_doc_unset(p, "SyncSource")
}

violation contains make_diag_full("pf-ssm-resource-data-sync-type-fields", "ERROR", name,
	"Properties.S3Destination",
	"SyncType is SyncToDestination but there is no S3Destination",
	"Add S3Destination",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ssm-resourcedatasync.html") if {
	some name in resources_of_type("AWS::SSM::ResourceDataSync")
	p := _pf_doc(name, "Properties")
	object.get(p, "SyncType", null) == "SyncToDestination"
	_pf_doc_unset(p, "S3Destination")
	_pf_doc_unset(p, "BucketName")
}
