package cdk_preflight

import rego.v1

# EC2 フリートとスポットフリートのどちらも、Type の省略時は maintain なので、書いてあるときだけ見る。
_pf_fms_paths := {
	"AWS::EC2::EC2Fleet": ["Properties.Type", "Properties.SpotOptions", "MaintenanceStrategies"],
	"AWS::EC2::SpotFleet": ["Properties.SpotFleetRequestConfigData.Type", "Properties.SpotFleetRequestConfigData", "SpotMaintenanceStrategies"],
}

violation contains make_diag_full("pf-ec2-fleet-maintenance-strategies-type", "ERROR", name,
	sprintf("%s.%s", [k[1], k[2]]),
	sprintf("%s is set on a fleet of type %s; only a maintain fleet replaces instances", [k[2], t]),
	"Set Type to maintain, or remove the maintenance strategies",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_FleetSpotMaintenanceStrategiesRequest.html") if {
	some type, k in _pf_fms_paths
	some name in resources_of_type(type)
	t := _pf_lit(name, k[0])
	t in {"instant", "request"}
	o := _pf_doc(name, k[1])
	_pf_doc_set(o, k[2])
}
