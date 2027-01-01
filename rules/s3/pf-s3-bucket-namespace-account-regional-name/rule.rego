package cdk_preflight

import rego.v1

_pf_s3bns_fix := "Replace BucketName with BucketNamePrefix, or end BucketName in -<account id>-<Region>-an"

_pf_s3bns_url := "https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-s3-bucket.html"

# The account and the Region are those of the stack, where they are known.
_pf_s3bns_ok(bn) if {
	m := regex.find_all_string_submatch_n(`-([0-9]{12})-([a-z]+(?:-[a-z]+)+-[0-9]+)-an$`, bn, 1)[0]
	not _pf_s3bns_other(m[1], "deploy_account")
	not _pf_s3bns_other(m[2], "deploy_region")
}

_pf_s3bns_other(v, "deploy_account") if v != data.cdk_preflight.deploy_account

_pf_s3bns_other(v, "deploy_region") if v != data.cdk_preflight.deploy_region

violation contains make_diag_full("pf-s3-bucket-namespace-account-regional-name", "ERROR", name, "Properties.BucketName",
	"BucketNamespace is account-regional, but BucketName does not end in -<account id>-<Region>-an with the account and the Region of the stack; CreateBucket fails with \"The requested bucket name did not include the account-regional namespace suffix\"",
	_pf_s3bns_fix, _pf_s3bns_url) if {
	some name in resources_of_type("AWS::S3::Bucket")
	resolve(name, "Properties.BucketNamespace") == "account-regional"
	bn := _pf_lit(name, "Properties.BucketName")
	is_string(bn)
	not _pf_s3bns_ok(bn)
}
