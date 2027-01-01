package cdk_preflight

import rego.v1

_pf_cf_logging_bucket_format_fix := "Use <bucket>.s3.<region>.amazonaws.com"

_pf_cf_logging_bucket_format_url := "https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-properties-cloudfront-distribution-distributionconfig.html"

violation contains make_diag_full("pf-cloudfront-logging-bucket-format", "ERROR", name, "Properties.DistributionConfig",
	sprintf("Logging.Bucket %v is not an S3 bucket DNS name", [bk]),
	_pf_cf_logging_bucket_format_fix, _pf_cf_logging_bucket_format_url) if {
	some name in resources_of_type("AWS::CloudFront::Distribution")
	cfg := _pf_cflib_config(name)
	lg := object.get(cfg, "Logging", null)
	is_object(lg)
	bk := object.get(lg, "Bucket", null)
	is_string(bk)
	bk != ""
	not endswith(bk, ".amazonaws.com")
}

# The Ref of a bucket is its bare name.
violation contains make_diag_full("pf-cloudfront-logging-bucket-format", "ERROR", name, "Properties.DistributionConfig",
	sprintf("Logging.Bucket is the Ref of %s, which is the bare bucket name; the create fails with \"The parameter Logging Bucket does not refer to a valid S3 bucket\"", [b.__ref]),
	"Use Fn::GetAtt <bucket>.RegionalDomainName or .DomainName", _pf_cf_logging_bucket_format_url) if {
	some name in resources_of_type("AWS::CloudFront::Distribution")
	b := input.resources[name].properties.DistributionConfig.Logging.Bucket
	b.__kind == "resource"
	b.__ref in resources_of_type("AWS::S3::Bucket")
}
