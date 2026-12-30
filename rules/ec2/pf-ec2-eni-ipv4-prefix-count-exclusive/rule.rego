package cdk_preflight

import rego.v1

# IPv6 側はまだ測っていないので見ない。
violation contains make_diag_full("pf-ec2-eni-ipv4-prefix-count-exclusive", "ERROR", name,
	"Properties.Ipv4PrefixCount",
	"Ipv4Prefixes and Ipv4PrefixCount are both set",
	"Keep Ipv4Prefixes or Ipv4PrefixCount, not both",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_CreateNetworkInterface.html") if {
	some name in resources_of_type("AWS::EC2::NetworkInterface")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "Ipv4Prefixes")
	_pf_doc_set(p, "Ipv4PrefixCount")
}
