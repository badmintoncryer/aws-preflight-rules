package cdk_preflight

import rego.v1

_pf_s3bns_fix := "Replace BucketName with BucketNamePrefix, or end BucketName in -<account id>-<Region>-an"

_pf_s3bns_url := "https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-s3-bucket.html"

violation contains make_diag_full("pf-s3-bucket-namespace-account-regional-name", "ERROR", name, "Properties.BucketName",
	"BucketNamespace is account-regional, but BucketName does not end in -<account id>-<Region>-an; CreateBucket fails with \"The requested bucket name did not include the account-regional namespace suffix\"",
	_pf_s3bns_fix, _pf_s3bns_url) if {
	some name in resources_of_type("AWS::S3::Bucket")
	resolve(name, "Properties.BucketNamespace") == "account-regional"
	bn := _pf_lit(name, "Properties.BucketName")
	is_string(bn)
	not regex.match(`-[0-9]{12}-[a-z0-9-]+-an$`, bn)
}
