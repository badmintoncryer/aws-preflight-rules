package cdk_preflight

import rego.v1

# データの保管場所を選べる GitHub は顧客ごとにホスト名が違う。
violation contains make_diag_full("pf-codeconnections-provider-endpoint-required", "ERROR", name,
	"Properties.ProviderEndpoint",
	"ProviderType GitHubEnterpriseCloudDataResidency has no ProviderEndpoint",
	"Add ProviderEndpoint with the https://<name>.ghe.com address",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-codeconnections-connection.html") if {
	some name in resources_of_type("AWS::CodeConnections::Connection")
	p := _pf_doc(name, "Properties")
	object.get(p, "ProviderType", null) == "GitHubEnterpriseCloudDataResidency"
	_pf_doc_unset(p, "ProviderEndpoint")
}
