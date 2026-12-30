package cdk_preflight

import rego.v1

# スキーマはどちらも任意としている。VpcId との併用は、CloudFormation が返事をしないまま止まるので確かめられなかった（2026-12-30）。
violation contains make_diag_full("pf-ec2-client-vpn-transit-gateway-zones-exclusive", "ERROR", name,
	"Properties.TransitGatewayConfiguration.AvailabilityZoneIds",
	"TransitGatewayConfiguration has both AvailabilityZones and AvailabilityZoneIds",
	"Keep only one of AvailabilityZones and AvailabilityZoneIds",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_CreateClientVpnEndpoint.html") if {
	some name in resources_of_type("AWS::EC2::ClientVpnEndpoint")
	t := _pf_doc(name, "Properties.TransitGatewayConfiguration")
	_pf_doc_set(t, "AvailabilityZones")
	_pf_doc_set(t, "AvailabilityZoneIds")
}
