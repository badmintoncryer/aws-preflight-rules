package cdk_preflight

import rego.v1

# NoExpiry が false なら ExpireTime と一緒でもよいので、true のときだけ見る。
violation contains make_diag_full("pf-location-api-key-expiry-exactly-one", "ERROR", name,
	"Properties.ExpireTime",
	"the key has neither ExpireTime nor NoExpiry",
	"Add ExpireTime, or NoExpiry true",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-location-apikey.html") if {
	some name in resources_of_type("AWS::Location::APIKey")
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, "ExpireTime")
	_pf_doc_unset(p, "NoExpiry")
}

violation contains make_diag_full("pf-location-api-key-expiry-exactly-one", "ERROR", name,
	"Properties.ExpireTime",
	"ExpireTime is set on a key with NoExpiry true",
	"Remove ExpireTime, or NoExpiry",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-location-apikey.html") if {
	some name in resources_of_type("AWS::Location::APIKey")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "ExpireTime")
	_pf_lit(name, "Properties.NoExpiry") == true
}
