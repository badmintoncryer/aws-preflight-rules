package cdk_preflight

import rego.v1

violation contains make_diag_full("tf-s3-object-tag-limit", "ERROR", name, "Properties.Tags",
	sprintf("Tags has %d entries; S3 allows at most 10 tags on an object", [n]), "Keep at most 10 tags on the object", "https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-tagging.html") if {
	some name in resources_of_type("AWS::S3::Object")
	t := resolve(name, "Properties.Tags")
	is_array(t)
	n := count(t)
	n > 10
}
