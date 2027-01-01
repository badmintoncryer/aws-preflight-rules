package cdk_preflight

import rego.v1

_pf_apgaish_url := "https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-apigateway-authorizer.html"

_pf_apgaish_fix := "Write method.request.header.<name>, e.g. method.request.header.Authorization"

# TOKEN and COGNITO_USER_POOLS read one request header. REQUEST takes a list of other sources
# as well (pf-apigw-request-authorizer-identity-source).
violation contains make_diag_full("pf-apigw-authorizer-identity-source-header", "ERROR", name,
	"Properties.IdentitySource",
	sprintf("IdentitySource '%s' is not a request header of the method; the authorizer create fails with \"Invalid token source expression: %s. The source must be a method request header\"", [s, s]),
	_pf_apgaish_fix, _pf_apgaish_url) if {
	some name in resources_of_type("AWS::ApiGateway::Authorizer")
	_pf_lit(name, "Properties.Type") in {"TOKEN", "COGNITO_USER_POOLS"}
	s := _pf_lit(name, "Properties.IdentitySource")
	is_string(s)
	s != ""

	# multivalueheader is accepted for both types (measured 2027-01-01).
	# Only the start is judged. What may follow the header name was not measured.
	not regex.match(`^method\.request\.(header|multivalueheader)\.[a-zA-Z0-9._-]`, s)
}

# pf-apigw-token-authorizer-identity-source has the same for TOKEN.
violation contains make_diag_full("pf-apigw-authorizer-identity-source-header", "ERROR", name,
	"Properties.IdentitySource",
	"a COGNITO_USER_POOLS authorizer has no IdentitySource; the authorizer create fails with \"IdentitySource cannot be empty\"",
	_pf_apgaish_fix, _pf_apgaish_url) if {
	some name in resources_of_type("AWS::ApiGateway::Authorizer")
	_pf_lit(name, "Properties.Type") == "COGNITO_USER_POOLS"
	_pf_doc_unset(_pf_doc(name, "Properties"), "IdentitySource")
}
