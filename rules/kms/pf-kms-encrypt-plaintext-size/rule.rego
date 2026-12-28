package cdk_preflight

import rego.v1

# The text itself stays out of the message: it is a secret.
violation contains make_diag_full("pf-kms-encrypt-plaintext-size", "ERROR", name, "Properties.Plaintext",
	sprintf("Plaintext has %d characters; Encrypt fails above 4,096 bytes", [n]),
	"Encrypt at most 4,096 bytes, or encrypt the data with a data key (GenerateDataKey)", "https://docs.aws.amazon.com/kms/latest/APIReference/API_Encrypt.html") if {
	some name in resources_of_type("AWS::KMS::Ciphertext")
	v := _pf_lit(name, "Properties.Plaintext")
	is_string(v)
	n := count(v)
	n > 4096
}
