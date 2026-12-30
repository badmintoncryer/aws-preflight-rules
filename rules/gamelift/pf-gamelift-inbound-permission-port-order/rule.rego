package cdk_preflight

import rego.v1

# スキーマは 2 つのポートの大小を見ない。GameLift::Fleet の EC2InboundPermissions は、ビルドの確認が先に来て測れなかったので見ない。
violation contains make_diag_full("pf-gamelift-inbound-permission-port-order", "ERROR", name,
	sprintf("Properties.InstanceInboundPermissions.%d.ToPort", [i]),
	sprintf("FromPort %d is above ToPort %d", [a, b]),
	"Swap the two ports",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-gamelift-containerfleet.html") if {
	some name in resources_of_type("AWS::GameLift::ContainerFleet")
	l := _pf_ll_raw(name, "Properties.InstanceInboundPermissions")
	is_array(l)
	some i, r in l
	a := _pf_onum(r, "FromPort")
	b := _pf_onum(r, "ToPort")
	a > b
}
