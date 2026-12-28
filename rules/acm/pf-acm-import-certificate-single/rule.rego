package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-acm-import-certificate-single", "ERROR", name, "Properties.Certificate",
	sprintf("Certificate holds %d certificates; ImportCertificate fails with \"The certificate field contains more than one certificate\"", [n]),
	"Keep only the certificate of the domain in Certificate, and move the others to CertificateChain", "https://docs.aws.amazon.com/acm/latest/APIReference/API_ImportCertificate.html") if {
	some name in resources_of_type("AWS::CertificateManager::Certificate")
	pem := _pf_lit(name, "Properties.Certificate")
	is_string(pem)
	n := count(split(pem, "-----BEGIN CERTIFICATE-----")) - 1
	n > 1
}
