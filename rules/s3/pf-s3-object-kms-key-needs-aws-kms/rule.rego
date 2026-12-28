package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-s3-object-kms-key-needs-aws-kms", "ERROR", name, "Properties.ServerSideEncryption",
	"ServerSideEncryption is AES256 although SSEKMSKeyId names a KMS key; PutObject fails with \"Server Side Encryption with AWS KMS managed key requires HTTP header x-amz-server-side-encryption : aws:kms\"",
	"Set ServerSideEncryption to aws:kms, or drop SSEKMSKeyId", "https://docs.aws.amazon.com/AmazonS3/latest/API/API_PutObject.html") if {
	some name in resources_of_type("AWS::S3::Object")
	_pf_lit(name, "Properties.ServerSideEncryption") == "AES256"
	key := resolve(name, "Properties.SSEKMSKeyId")
	key != ""
	key != null
}
