package cdk_preflight

import rego.v1

# IPv6 の範囲は、持ち込みのプールか IPAM のプールからしか選べない。
violation contains make_diag_full("pf-ec2-vpc-cidr-block-ipv6-pool", "ERROR", name,
	"Properties.Ipv6CidrBlock",
	"Ipv6CidrBlock is set without Ipv6Pool or Ipv6IpamPoolId",
	"Add Ipv6Pool or Ipv6IpamPoolId, or use AmazonProvidedIpv6CidrBlock instead",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_AssociateVpcCidrBlock.html") if {
	some name in resources_of_type("AWS::EC2::VPCCidrBlock")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "Ipv6CidrBlock")
	_pf_doc_unset(p, "Ipv6Pool")
	_pf_doc_unset(p, "Ipv6IpamPoolId")
}
