package cdk_preflight

import rego.v1

_pf_iampwp_max := {"MinimumPasswordLength": 128, "MaxPasswordAge": 1095, "PasswordReusePrevention": 24}

violation contains make_diag_full("pf-iam-account-password-policy-max", "ERROR", name, sprintf("Properties.%s", [k]),
	sprintf("%s is %v; UpdateAccountPasswordPolicy accepts at most %d", [k, v, hi]),
	sprintf("Set %s to %d or less", [k, hi]), "https://docs.aws.amazon.com/IAM/latest/APIReference/API_UpdateAccountPasswordPolicy.html") if {
	some name in resources_of_type("AWS::IAM::AccountPasswordPolicy")
	some k, hi in _pf_iampwp_max
	v := _pf_tonum(_pf_lit(name, sprintf("Properties.%s", [k])))
	v > hi
}
