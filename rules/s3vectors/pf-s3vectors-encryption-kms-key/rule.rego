package cdk_preflight

import rego.v1

# 汎用バケットと違い、鍵を省いて AWS 管理の鍵を使うことはできない。
violation contains make_diag_full("pf-s3vectors-encryption-kms-key", "ERROR", name,
	"Properties.EncryptionConfiguration.KmsKeyArn",
	"SseType is aws:kms but there is no KmsKeyArn; S3 Vectors has no default KMS key",
	"Add KmsKeyArn, or use AES256",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-s3vectors-vectorbucket.html") if {
	some type in ["AWS::S3Vectors::Index", "AWS::S3Vectors::VectorBucket"]
	some name in resources_of_type(type)
	e := _pf_doc(name, "Properties.EncryptionConfiguration")
	object.get(e, "SseType", null) == "aws:kms"
	_pf_doc_unset(e, "KmsKeyArn")
}

violation contains make_diag_full("pf-s3vectors-encryption-kms-key", "ERROR", name,
	"Properties.EncryptionConfiguration.KmsKeyArn",
	"KmsKeyArn is set but SseType is AES256",
	"Set SseType to aws:kms, or remove KmsKeyArn",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-s3vectors-vectorbucket.html") if {
	some type in ["AWS::S3Vectors::Index", "AWS::S3Vectors::VectorBucket"]
	some name in resources_of_type(type)
	e := _pf_doc(name, "Properties.EncryptionConfiguration")
	object.get(e, "SseType", null) == "AES256"
	_pf_doc_set(e, "KmsKeyArn")
}
