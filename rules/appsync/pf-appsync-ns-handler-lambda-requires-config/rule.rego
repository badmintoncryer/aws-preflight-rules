package cdk_preflight

import rego.v1

# The data source that the handler names, when it is in this template.
_pf_nshlrc_type(name, h) := t if {
	some ds in resources_of_type("AWS::AppSync::DataSource")
	resolve(ds, "Properties.ApiId") == resolve(name, "Properties.ApiId")
	n := object.get(h.Integration, "DataSourceName", null)
	_pf_nshlrc_named(ds, n)
	t := _pf_lit(ds, "Properties.Type")
}

_pf_nshlrc_named(ds, n) if resolve(ds, "Properties.Name") == n

violation contains make_diag_full("pf-appsync-ns-handler-lambda-requires-config", "ERROR", name,
	"Properties.HandlerConfigs",
	sprintf("HandlerConfigs.%s.Behavior is DIRECT but its Integration names a data source of type %s; the namespace create fails with \"Handlers with DIRECT behavior must use a Lambda data source\"", [k, t]),
	"Name an AWS_LAMBDA data source, or use Behavior: CODE",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-appsync-channelnamespace.html") if {
	some name in resources_of_type("AWS::AppSync::ChannelNamespace")
	hc := resolve(name, "Properties.HandlerConfigs")
	is_object(hc)
	some k, h in hc
	h.Behavior == "DIRECT"
	t := _pf_nshlrc_type(name, h)
	t != "AWS_LAMBDA"
}
