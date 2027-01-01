package cdk_preflight

import rego.v1

_pf_lekkp_fix := "Add a key policy statement allowing lambda.amazonaws.com to kms:Decrypt"

_pf_lekkp_url := "https://docs.aws.amazon.com/lambda/latest/dg/invocation-eventfiltering.html"

# The developer guide writes the principal with the Region: lambda.us-east-1.amazonaws.com.
# That of another Region is refused (lambda.eu-west-1 in us-east-1, measured 2027-01-01).
_pf_lekkp_regional(k) if {
	some st in _pf_kpol_stmts(k)
	some p in regex.find_n(`"lambda\.[a-z0-9-]+\.amazonaws\.com(?:\.cn)?"`, json.marshal(_pf_oval(st, ["Principal", "Service"])), -1)
	not _pf_lekkp_elsewhere(p)
	_pf_kpol_may_allow(k, trim(p, `"`))
}

_pf_lekkp_elsewhere(p) if split(p, ".")[1] != data.cdk_preflight.deploy_region

violation contains make_diag_full("pf-lambda-esm-kms-key-policy-lambda-principal", "ERROR", k,
	"Properties.KeyPolicy",
	sprintf("key '%v' encrypts filter criteria but its policy never allows the service principal of Lambda in this Region; the mapping create fails with \"Lambda service principal was denied access to decrypt your filter criteria\"", [k]),
	_pf_lekkp_fix, _pf_lekkp_url) if {
	some name in _pf_lam_esm
	k := resolve(name, "Properties.KmsKeyArn")
	k in resources_of_type("AWS::KMS::Key")
	not _pf_kpol_may_allow(k, "lambda.amazonaws.com")
	not _pf_lekkp_regional(k)
}
