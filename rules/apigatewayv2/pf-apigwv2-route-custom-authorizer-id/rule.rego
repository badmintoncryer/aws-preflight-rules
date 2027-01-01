package cdk_preflight

import rego.v1

# pf-apigwv2-route-jwt-authorizer-id has the same for JWT.
violation contains make_diag_full("pf-apigwv2-route-custom-authorizer-id", "ERROR", name,
	"Properties.AuthorizerId",
	"AuthorizationType is CUSTOM but AuthorizerId is not set; the route create fails with \"Setting the authorization type to CUSTOM or COGNITO_USER_POOLS requires a valid authorizer.\"",
	"Set AuthorizerId to the Lambda authorizer this route should use",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-apigatewayv2-route.html") if {
	some name in resources_of_type("AWS::ApiGatewayV2::Route")
	_pf_lit(name, "Properties.AuthorizationType") == "CUSTOM"
	_pf_doc_unset(_pf_doc(name, "Properties"), "AuthorizerId")
}
