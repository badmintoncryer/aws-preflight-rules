package cdk_preflight

import rego.v1

# private, bucket-owner-read and bucket-owner-full-control are accepted although ACLs are disabled
_pf_s3oad_rejected := {"public-read", "public-read-write", "authenticated-read", "aws-exec-read"}

_pf_s3oad_object contains [name, acl, bucket] if {
	some name in resources_of_type("AWS::S3::Object")
	acl := _pf_lit(name, "Properties.ACL")
	acl in _pf_s3oad_rejected
	bucket := resolve(name, "Properties.Bucket")
	bucket in resources_of_type("AWS::S3::Bucket")
}

violation contains make_diag_full("pf-s3-object-acl-disabled", "ERROR", name, "Properties.ACL",
	sprintf("ACL '%s' cannot be set in bucket %s, whose ObjectOwnership is BucketOwnerEnforced; PutObject fails with \"The bucket does not allow ACLs\"", [acl, bucket]),
	"Drop ACL, or set ObjectOwnership of the bucket to BucketOwnerPreferred", "https://docs.aws.amazon.com/AmazonS3/latest/userguide/about-object-ownership.html") if {
	some [name, acl, bucket] in _pf_s3oad_object
	_pf_lit(bucket, "Properties.OwnershipControls.Rules.0.ObjectOwnership") == "BucketOwnerEnforced"
}

# A warning: a bucket from before April 2023 may still have ACLs enabled, and the template does not show how old it is
violation contains make_diag_full("pf-s3-object-acl-disabled", "WARN", name, "Properties.ACL",
	sprintf("ACL '%s' cannot be set in bucket %s if it was created since April 2023: ACLs are disabled by default, and PutObject fails with \"The bucket does not allow ACLs\"", [acl, bucket]),
	"Drop ACL, or set ObjectOwnership of the bucket to BucketOwnerPreferred", "https://docs.aws.amazon.com/AmazonS3/latest/userguide/about-object-ownership.html") if {
	some [name, acl, bucket] in _pf_s3oad_object
	not _pf_raw_present(bucket, "Properties.OwnershipControls")
}
