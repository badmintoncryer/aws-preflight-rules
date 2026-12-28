package cdk_preflight

import rego.v1

# An imported certificate has certificate_body, and the provider fills in its domain_name.
_pf_acmvmr_set := {"validation_method", "certificate_authority_arn", "certificate_body"}

violation contains make_diag_full("tf-acm-validation-method-required", "ERROR", name, "Properties.domain_name",
	"The certificate has neither validation_method nor certificate_authority_arn; the provider stops the apply with \"`certificate_authority_arn` or `validation_method` must be set when creating an ACM certificate\"",
	"Set validation_method to DNS or EMAIL, or certificate_authority_arn for a certificate of a private CA",
	"https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/acm_certificate") if {
	some name in resources_of_type("aws_acm_certificate")
	domain := _pf_lit(name, "Properties.domain_name")
	is_string(domain)
	domain != ""
	props := object.get(input.resources[name], "properties", {})
	every k in _pf_acmvmr_set { object.get(props, k, null) in {null, ""} }
}
