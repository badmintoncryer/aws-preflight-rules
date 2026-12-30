package cdk_preflight

import rego.v1

# スキーマはどちらも任意としている。
violation contains make_diag_full("pf-ec2-host-instance-family-type-exclusive", "ERROR", name,
	"Properties.InstanceFamily",
	"InstanceFamily and InstanceType are both set",
	"Keep InstanceFamily for a mixed host, or InstanceType for one size",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_AllocateHosts.html") if {
	some name in resources_of_type("AWS::EC2::Host")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "InstanceFamily")
	_pf_doc_set(p, "InstanceType")
}
