package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-cognito-mfa-off-with-enabled-mfas", "ERROR", name,
	"Properties.EnabledMfas",
	"MfaConfiguration is OFF but EnabledMfas lists MFA factors; the MFA config call rejects factors while MFA is off",
	"Set MfaConfiguration to ON or OPTIONAL, or drop EnabledMfas",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cognito-userpool.html") if {
	some name in resources_of_type("AWS::Cognito::UserPool")
	resolve(name, "Properties.MfaConfiguration") == "OFF"
	_pf_unconditional_list(name, "Properties.EnabledMfas")
	count(flatten_list(name, "Properties.EnabledMfas")) > 0
}

# MFA is off when MfaConfiguration is left out. Measured with SOFTWARE_TOKEN_MFA.
violation contains make_diag_full("pf-cognito-mfa-off-with-enabled-mfas", "ERROR", name,
	"Properties.EnabledMfas",
	"EnabledMfas lists SOFTWARE_TOKEN_MFA but MfaConfiguration is not set, which means OFF; the pool create fails with \"Invalid MFA configuration given, can't turn off MFA and configure an MFA together.\"",
	"Set MfaConfiguration to ON or OPTIONAL, or drop EnabledMfas",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cognito-userpool.html") if {
	some name in resources_of_type("AWS::Cognito::UserPool")
	_pf_doc_unset(_pf_doc(name, "Properties"), "MfaConfiguration")
	_pf_unconditional_list(name, "Properties.EnabledMfas")
	some f in flatten_list(name, "Properties.EnabledMfas")
	f.value == "SOFTWARE_TOKEN_MFA"
}
