package cdk_preflight

import rego.v1

# Anything but letters, digits, dots and hyphens is refused ("contains invalid
# characters"). Their order is not checked: localhost, Example.com, -a.example.com and
# a..example.com are accepted (measured 2027-01-01).
violation contains make_diag_full("pf-cognito-web-authn-relying-party-format", "ERROR", name,
	"Properties.WebAuthnRelyingPartyID",
	sprintf("WebAuthnRelyingPartyID '%s' is not a bare domain name; the user pool create fails with \"RelyingPartyId contains invalid characters\"", [v]),
	"Use the domain only (example.com), with no scheme, port, path, underscore or wildcard",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cognito-userpool.html") if {
	some name in resources_of_type("AWS::Cognito::UserPool")
	v := resolve(name, "Properties.WebAuthnRelyingPartyID")
	is_string(v)
	not input.resources[v]
	not regex.match(`^[A-Za-z0-9.-]*$`, v)
}
