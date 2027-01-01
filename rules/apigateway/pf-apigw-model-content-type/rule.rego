package cdk_preflight

import rego.v1

# "$default" and parameters after the media type ("; charset=utf-8") are accepted.
_pf_apgmct_ok(ct) if ct == "$default"

_pf_apgmct_ok(ct) if regex.match(`^[a-zA-Z0-9.+-]+/[a-zA-Z0-9.+-]+(\s*;.*)?$`, ct)

violation contains make_diag_full("pf-apigw-model-content-type", "ERROR", name,
	"Properties.ContentType",
	sprintf("ContentType '%s' is not a media type; the model create fails with \"Invalid content type specified: %s\"", [ct, ct]),
	"Use a media type such as application/json",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-apigateway-model.html") if {
	some name in resources_of_type("AWS::ApiGateway::Model")
	ct := resolve(name, "Properties.ContentType")
	is_string(ct)
	not input.resources[ct]
	not _pf_apgmct_ok(ct)
}
