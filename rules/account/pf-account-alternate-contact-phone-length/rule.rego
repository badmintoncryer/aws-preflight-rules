package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-account-alternate-contact-phone-length", "ERROR", name, "Properties.PhoneNumber",
	sprintf("PhoneNumber has %d characters; PutAlternateContact fails with \"is too long (maximum allowed: 25)\"", [n]),
	"Shorten PhoneNumber to at most 25 characters", "https://docs.aws.amazon.com/accounts/latest/reference/API_PutAlternateContact.html") if {
	some name in resources_of_type("AWS::Account::AlternateContact")
	v := _pf_lit(name, "Properties.PhoneNumber")
	is_string(v)
	n := count(v)
	n > 25
}
