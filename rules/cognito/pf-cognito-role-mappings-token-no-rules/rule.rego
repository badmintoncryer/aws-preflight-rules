package cdk_preflight

import rego.v1

# RulesConfiguration beside Type Token is accepted for a user pool client of the identity pool.
# Token mappings only work for those clients, so an identity pool without any rejects every one.
violation contains make_diag_full("pf-cognito-role-mappings-token-no-rules", "ERROR", name,
	sprintf("Properties.RoleMappings.%s.RulesConfiguration", [k]),
	sprintf("role mapping '%s' is Type Token with a RulesConfiguration, and the identity pool has no CognitoIdentityProviders; the roles call accepts Token only for a user pool client of the identity pool", [k]),
	"Set Type to Rules, or add the user pool client to CognitoIdentityProviders of the identity pool",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cognito-identitypoolroleattachment.html") if {
	some name in resources_of_type("AWS::Cognito::IdentityPoolRoleAttachment")
	rm := resolve(name, "Properties.RoleMappings")
	is_object(rm)
	pool := resolve(name, "Properties.IdentityPoolId")
	pool in resources_of_type("AWS::Cognito::IdentityPool")
	_pf_coglib_absent(_pf_coglib_g1(pool, "CognitoIdentityProviders"))
	some k, v in rm
	_pf_coglib_at(v, "Type") == "Token"
	_pf_coglib_set(_pf_coglib_at(v, "RulesConfiguration"))
}
