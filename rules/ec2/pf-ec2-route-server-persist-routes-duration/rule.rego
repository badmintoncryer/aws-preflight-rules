package cdk_preflight

import rego.v1

# スキーマはどちらも任意としている。
violation contains make_diag_full("pf-ec2-route-server-persist-routes-duration", "ERROR", name,
	"Properties.PersistRoutesDuration",
	"PersistRoutes is enable but there is no PersistRoutesDuration",
	"Add PersistRoutesDuration, 1 to 5 minutes",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-routeserver.html") if {
	some name in resources_of_type("AWS::EC2::RouteServer")
	p := _pf_doc(name, "Properties")
	object.get(p, "PersistRoutes", null) == "enable"
	_pf_doc_unset(p, "PersistRoutesDuration")
}

violation contains make_diag_full("pf-ec2-route-server-persist-routes-duration", "ERROR", name,
	"Properties.PersistRoutesDuration",
	"PersistRoutesDuration is set but PersistRoutes is disable",
	"Remove PersistRoutesDuration, or set PersistRoutes to enable",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-routeserver.html") if {
	some name in resources_of_type("AWS::EC2::RouteServer")
	p := _pf_doc(name, "Properties")
	object.get(p, "PersistRoutes", null) == "disable"
	_pf_doc_set(p, "PersistRoutesDuration")
}
