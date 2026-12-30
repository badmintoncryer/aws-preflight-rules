package cdk_preflight

import rego.v1

# NTLM は User と Password、KERBEROS は principal と keytab で名乗る。DNS を指定できるのは KERBEROS だけ。
violation contains make_diag_full("pf-datasync-smb-authentication-fields", "ERROR", name,
	"Properties.DnsIpAddresses",
	"DnsIpAddresses is set with NTLM authentication; only KERBEROS uses it",
	"Remove DnsIpAddresses, or use KERBEROS",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-datasync-locationsmb.html") if {
	some name in resources_of_type("AWS::DataSync::LocationSMB")
	p := _pf_doc(name, "Properties")
	object.get(p, "AuthenticationType", null) == "NTLM"
	_pf_doc_set(p, "DnsIpAddresses")
}

violation contains make_diag_full("pf-datasync-smb-authentication-fields", "ERROR", name,
	sprintf("Properties.%s", [k]),
	sprintf("%s is set with KERBEROS authentication, which signs in with KerberosPrincipal and KerberosKeytab", [k]),
	"Remove User and Password, or use NTLM",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-datasync-locationsmb.html") if {
	some name in resources_of_type("AWS::DataSync::LocationSMB")
	p := _pf_doc(name, "Properties")
	object.get(p, "AuthenticationType", null) == "KERBEROS"
	some k in ["User", "Password"]
	_pf_doc_set(p, k)
}
