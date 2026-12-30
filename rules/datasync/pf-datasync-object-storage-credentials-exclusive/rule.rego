package cdk_preflight

import rego.v1

# スキーマは資格情報の 5 つの欄をどれも任意としている。
violation contains make_diag_full("pf-datasync-object-storage-credentials-exclusive", "ERROR", name,
	sprintf("Properties.%s", [k]),
	sprintf("%s is set together with FederatedIdentity; a location takes one way to sign in", [k]),
	"Keep FederatedIdentity or the access key fields, not both",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-datasync-locationobjectstorage.html") if {
	some name in resources_of_type("AWS::DataSync::LocationObjectStorage")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "FederatedIdentity")
	some k in ["AccessKey", "SecretKey", "CustomSecretConfig", "CmkSecretConfig"]
	_pf_doc_set(p, k)
}
