package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-cognito-idp-saml-metadata-exclusive", "ERROR", name,
	"Properties.ProviderDetails.MetadataFile",
	"ProviderDetails has both MetadataURL and MetadataFile; the provider create fails with \"Only one of the MetadataURL or MetadataFile should be provided.\"",
	"Keep one metadata source: MetadataURL or MetadataFile",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-cognito-userpoolidentityprovider.html") if {
	some name in resources_of_type("AWS::Cognito::UserPoolIdentityProvider")
	resolve(name, "Properties.ProviderType") == "SAML"
	_pf_cgisme_url(_pf_coglib_g2(name, "ProviderDetails", "MetadataURL"))
	_pf_coglib_set(_pf_coglib_g2(name, "ProviderDetails", "MetadataFile"))
}

# An empty MetadataURL beside MetadataFile deploys, so the URL has to be known not to be empty. A
# parameter may be; Fn::Sub or Fn::Join that starts with literal text is not.
_pf_cgisme_url(v) if {
	is_string(v)
	not v in {"", "__pf_absent"}
}

_pf_cgisme_url(v) if v.__ref

_pf_cgisme_url(v) if regex.match(`^(Sub:[^$]|Join:[^{])`, v.__dynamic)
