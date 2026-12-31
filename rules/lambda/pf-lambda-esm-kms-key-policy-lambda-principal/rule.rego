package cdk_preflight

import rego.v1

_pf_lekkp_fix := "Add a key policy statement allowing lambda.amazonaws.com to kms:Decrypt"

_pf_lekkp_url := "https://docs.aws.amazon.com/lambda/latest/dg/invocation-eventfiltering.html"

violation contains make_diag_full("pf-lambda-esm-kms-key-policy-lambda-principal", "ERROR", k,
	"Properties.KeyPolicy",
	sprintf("key '%v' encrypts filter criteria but its policy never allows the lambda.amazonaws.com service principal; the mapping create fails on kms:Decrypt", [k]),
	_pf_lekkp_fix, _pf_lekkp_url) if {
	some name in _pf_lam_esm
	k := resolve(name, "Properties.KmsKeyArn")
	k in resources_of_type("AWS::KMS::Key")
	not _pf_kpol_may_allow(k, "lambda.amazonaws.com")
}
