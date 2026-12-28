package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-ec2-spot-max-price-min", "ERROR", name, "Properties.InstanceMarketOptions.SpotOptions.MaxPrice",
	sprintf("MaxPrice is %v; RunInstances fails with \"is an invalid spot instance price\"", [v]),
	"Drop MaxPrice, which then is the On-Demand price, or set it to at least 0.001", "https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_SpotMarketOptions.html") if {
	some name in resources_of_type("AWS::EC2::Instance")
	v := _pf_tonum(_pf_lit(name, "Properties.InstanceMarketOptions.SpotOptions.MaxPrice"))
	v < 0.001
}
