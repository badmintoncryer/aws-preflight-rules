package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-s3-object-metadata-size", "ERROR", name, "Properties.Metadata",
	sprintf("Metadata has %d characters in names and values; PutObject fails with \"Your metadata headers exceed the maximum allowed metadata size\" above 2,048 bytes", [n]),
	"Keep the names and values of Metadata within 2,048 bytes in total", "https://docs.aws.amazon.com/AmazonS3/latest/userguide/UsingMetadata.html") if {
	some name in resources_of_type("AWS::S3::Object")
	m := object.get(input.resources[name].properties, "Metadata", null)
	_pf_countable_entries(m)
	n := sum([x | some k, v in m; is_string(v); x := count(k) + count(v)])
	n > 2048
}
