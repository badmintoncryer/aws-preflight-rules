package cdk_preflight

import rego.v1

_pf_lekkp_fix := "Add a key policy statement allowing lambda.amazonaws.com to kms:Decrypt"

_pf_lekkp_url := "https://docs.aws.amazon.com/lambda/latest/dg/invocation-eventfiltering.html"

# The developer guide writes the principal with the Region: lambda.us-east-1.amazonaws.com.
_pf_lekkp_regional(k) if {
	some st in _pf_kpol_stmts(k)
	some p in regex.find_n(`"lambda\.[a-z0-9-]+\.amazonaws\.com(?:\.cn)?"`, json.marshal(_pf_oval(st, ["Principal", "Service"])), -1)
	_pf_kpol_may_allow(k, trim(p, `"`))
}

violation contains make_diag_full("pf-lambda-esm-kms-key-policy-lambda-principal", "ERROR", k,
	"Properties.KeyPolicy",
	sprintf("key '%v' encrypts filter criteria but its policy never allows the lambda.amazonaws.com service principal; the mapping create fails on kms:Decrypt", [k]),
	_pf_lekkp_fix, _pf_lekkp_url) if {
	some name in _pf_lam_esm
	k := resolve(name, "Properties.KmsKeyArn")
	k in resources_of_type("AWS::KMS::Key")
	not _pf_kpol_may_allow(k, "lambda.amazonaws.com")
	not _pf_lekkp_regional(k)
}
