package cdk_preflight

import rego.v1

# EC2 フリートとスポットフリートは同じ設定を別の場所に持つ。maintain でないフリートは pf-ec2-fleet-maintenance-strategies-type が見る。
_pf_frb_paths := {
	"AWS::EC2::EC2Fleet": ["Properties.SpotOptions.MaintenanceStrategies.CapacityRebalance", "Properties.Type"],
	"AWS::EC2::SpotFleet": ["Properties.SpotFleetRequestConfigData.SpotMaintenanceStrategies.CapacityRebalance", "Properties.SpotFleetRequestConfigData.Type"],
}

violation contains make_diag_full("pf-ec2-fleet-rebalance-termination-delay", "ERROR", name,
	sprintf("%s.TerminationDelay", [path]),
	"ReplacementStrategy is launch-before-terminate but there is no TerminationDelay",
	"Add TerminationDelay, 120 to 7200 seconds",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_FleetSpotCapacityRebalanceRequest.html") if {
	some type, k in _pf_frb_paths
	some name in resources_of_type(type)
	path := k[0]
	not _pf_lit(name, k[1]) in {"instant", "request"}
	c := _pf_doc(name, path)
	object.get(c, "ReplacementStrategy", null) == "launch-before-terminate"
	_pf_doc_unset(c, "TerminationDelay")
}

violation contains make_diag_full("pf-ec2-fleet-rebalance-termination-delay", "ERROR", name,
	sprintf("%s.TerminationDelay", [path]),
	"TerminationDelay is set with ReplacementStrategy launch, which does not end the old instance",
	"Remove TerminationDelay, or use launch-before-terminate",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_FleetSpotCapacityRebalanceRequest.html") if {
	some type, k in _pf_frb_paths
	some name in resources_of_type(type)
	path := k[0]
	not _pf_lit(name, k[1]) in {"instant", "request"}
	c := _pf_doc(name, path)
	object.get(c, "ReplacementStrategy", null) == "launch"
	_pf_doc_set(c, "TerminationDelay")
}
