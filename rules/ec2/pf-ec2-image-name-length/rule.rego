package cdk_preflight

import rego.v1

_pf_ec2img_bad(v) if count(v) < 3

_pf_ec2img_bad(v) if count(v) > 128

violation contains make_diag_full("pf-ec2-image-name-length", "ERROR", name, "Properties.Name",
	sprintf("Name has %d characters; RegisterImage fails with \"AMI names must be between 3 and 128 characters long\"", [count(v)]),
	"Use a name of 3 to 128 characters", "https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_RegisterImage.html") if {
	some name in resources_of_type("AWS::EC2::Image")
	v := _pf_lit(name, "Properties.Name")
	is_string(v)
	_pf_ec2img_bad(v)
}
