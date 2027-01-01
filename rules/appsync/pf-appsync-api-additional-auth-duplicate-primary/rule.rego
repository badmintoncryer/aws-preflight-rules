package cdk_preflight

import rego.v1

# API_KEY and AWS_LAMBDA have their own rules; excluded here so one
# template never trips two.
_pf_apiadditionalauthduplicateprimary_providers(n) := pfv if {
	_pf_static_list(n, "Properties.AdditionalAuthenticationProviders")
	more := [p.value | some p in flatten_list(n, "Properties.AdditionalAuthenticationProviders")]
	pfv := array.concat([input.resources[n].properties], more)
}

# An API may have several user pools and several OpenID Connect issuers, so these
# two repeat only with the same pool or issuer.
_pf_apiadditionalauthduplicateprimary_key(p) := [t, ""] if {
	t := _pf_oval(p, "AuthenticationType")
	not t in {"API_KEY", "AWS_LAMBDA", "", "AMAZON_COGNITO_USER_POOLS", "OPENID_CONNECT"}
}

_pf_apiadditionalauthduplicateprimary_key(p) := [t, _pf_oval(p, ["UserPoolConfig", "UserPoolId"])] if {
	t := _pf_oval(p, "AuthenticationType")
	t == "AMAZON_COGNITO_USER_POOLS"
}

_pf_apiadditionalauthduplicateprimary_key(p) := [t, _pf_oval(p, ["OpenIDConnectConfig", "Issuer"])] if {
	t := _pf_oval(p, "AuthenticationType")
	t == "OPENID_CONNECT"
}

violation contains make_diag_full("pf-appsync-api-additional-auth-duplicate-primary", "ERROR", name,
	"Properties.AdditionalAuthenticationProviders",
	sprintf("authentication mode '%s' appears more than once across AuthenticationType and AdditionalAuthenticationProviders; the API create rejects duplicate authentication providers", [t]),
	"List each authentication mode once",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-properties-appsync-graphqlapi-additionalauthenticationprovider.html") if {
	some name in resources_of_type("AWS::AppSync::GraphQLApi")
	providers := _pf_apiadditionalauthduplicateprimary_providers(name)
	some i, p in providers
	some j, q in providers
	j > i
	k := _pf_apiadditionalauthduplicateprimary_key(p)
	k == _pf_apiadditionalauthduplicateprimary_key(q)
	t := k[0]
}
