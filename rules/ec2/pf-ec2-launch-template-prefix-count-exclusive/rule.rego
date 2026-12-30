package cdk_preflight

import rego.v1

# IPv4 と IPv6 のそれぞれで、並べるか個数を言うかのどちらか。
violation contains make_diag_full("pf-ec2-launch-template-prefix-count-exclusive", "ERROR", name,
	sprintf("Properties.LaunchTemplateData.NetworkInterfaces.%d.%sPrefixCount", [i, v]),
	sprintf("%sPrefixes and %sPrefixCount are both set", [v, v]),
	"Keep the prefix list or the count, not both",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_LaunchTemplateInstanceNetworkInterfaceSpecificationRequest.html") if {
	some name in resources_of_type("AWS::EC2::LaunchTemplate")
	l := _pf_ll_raw(name, "Properties.LaunchTemplateData.NetworkInterfaces")
	is_array(l)
	some i, n in l
	some v in ["Ipv4", "Ipv6"]
	_pf_doc_set(n, sprintf("%sPrefixes", [v]))
	_pf_doc_set(n, sprintf("%sPrefixCount", [v]))
}
