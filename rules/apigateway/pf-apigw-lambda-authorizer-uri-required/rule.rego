package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-apigw-lambda-authorizer-uri-required", "ERROR", name,
	"Properties.AuthorizerUri",
	sprintf("a %s authorizer has no AuthorizerUri; the authorizer create fails with \"AuthorizerUri cannot be empty\"", [type]),
	"Set AuthorizerUri to arn:<partition>:apigateway:<region>:lambda:path/2015-03-31/functions/<function arn>/invocations",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-apigateway-authorizer.html") if {
	some name in resources_of_type("AWS::ApiGateway::Authorizer")
	type := _pf_lit(name, "Properties.Type")
	type in {"TOKEN", "REQUEST"}
	_pf_doc_unset(_pf_doc(name, "Properties"), "AuthorizerUri")
}
