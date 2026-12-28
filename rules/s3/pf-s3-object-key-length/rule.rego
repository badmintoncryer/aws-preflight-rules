package cdk_preflight

import rego.v1

# Characters are counted, not bytes: a key with other characters than ASCII is longer than this in UTF-8, never shorter.
violation contains make_diag_full("pf-s3-object-key-length", "ERROR", name, "Properties.Key",
	sprintf("Key has %d characters; PutObject fails with \"Your key is too long\" above 1,024 bytes", [n]),
	"Shorten the key to at most 1,024 bytes in UTF-8", "https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-keys.html") if {
	some name in resources_of_type("AWS::S3::Object")
	k := _pf_lit(name, "Properties.Key")
	is_string(k)
	n := count(k)
	n > 1024
}
