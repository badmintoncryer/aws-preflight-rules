package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-appsync-code-no-continue", "ERROR", name,
	"Properties.Code",
	"the APPSYNC_JS handler uses continue statements; the create call fails because the AppSync JavaScript runtime rejects them at parse time",
	"Restructure the loop body with an if",
	"https://docs.aws.amazon.com/appsync/latest/devguide/resolver-reference-js-version.html") if {
	some _t in {"AWS::AppSync::FunctionConfiguration", "AWS::AppSync::Resolver"}
	some name in resources_of_type(_t)
	regex.match(`(^|[^.\w$])continue\s*($|[;}A-Za-z_$])`, _pf_appsync_js(name))
}
