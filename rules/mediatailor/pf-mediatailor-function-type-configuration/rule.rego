package cdk_preflight

import rego.v1

# スキーマは 7 つの設定をどれも任意としている。
_pf_mtft_fields := {
	"HTTP_REQUEST": "HttpRequestConfiguration",
	"AWS_SERVICE_REQUEST": "AwsServiceRequestConfiguration",
	"CUSTOM_OUTPUT": "CustomOutputConfiguration",
	"CONCURRENT_EXECUTOR": "ConcurrentExecutorConfiguration",
	"SEQUENTIAL_EXECUTOR": "SequentialExecutorConfiguration",
	"VAST_REQUEST": "VastRequestConfiguration",
	"HLS_TAG_PROCESSOR": "HlsTagProcessorConfiguration",
}

violation contains make_diag_full("pf-mediatailor-function-type-configuration", "ERROR", name,
	sprintf("Properties.%s", [k]),
	sprintf("FunctionType is %s but there is no %s", [t, k]),
	"Add the configuration that belongs to the FunctionType",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-mediatailor-function.html") if {
	some name in resources_of_type("AWS::MediaTailor::Function")
	t := _pf_lit(name, "Properties.FunctionType")
	k := _pf_mtft_fields[t]
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, k)
}

violation contains make_diag_full("pf-mediatailor-function-type-configuration", "ERROR", name,
	sprintf("Properties.%s", [k]),
	sprintf("%s does not belong to FunctionType %s", [k, t]),
	"Remove the configuration of the other type",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-mediatailor-function.html") if {
	some name in resources_of_type("AWS::MediaTailor::Function")
	t := _pf_lit(name, "Properties.FunctionType")
	some u, k in _pf_mtft_fields
	_pf_mtft_fields[t]
	u != t
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, k)
}
