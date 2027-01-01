package cdk_preflight

import rego.v1

# An empty value is accepted. Blanks around the ARN and upper case are too, where
# API Gateway assumes no role itself: HTTP, HTTP_PROXY and MOCK. AWS and AWS_PROXY
# refuse them (measured 2027-01-01).
_pf_apgica_ok(_, c) if trim_space(c) == ""

_pf_apgica_ok(_, c) if startswith(c, "arn:")

_pf_apgica_ok(name, c) if {
	startswith(lower(trim_space(c)), "arn:")
	not resolve(name, "Properties.Integration.Type") in {"AWS", "AWS_PROXY"}
}

violation contains make_diag_full("pf-apigw-integration-credentials-arn", "ERROR", name,
	"Properties.Integration.Credentials",
	sprintf("Integration.Credentials '%s' is not an ARN; the method create fails with \"Invalid ARN specified in the request\" or, for AWS and AWS_PROXY, \"Invalid role ARN\"", [c]),
	"Use the IAM role ARN to assume (or arn:aws:iam::*:user/* to pass the caller's credentials)",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-properties-apigateway-method-integration.html") if {
	some name in resources_of_type("AWS::ApiGateway::Method")
	c := resolve(name, "Properties.Integration.Credentials")
	is_string(c)
	not input.resources[c]
	not _pf_apgica_ok(name, c)
}
