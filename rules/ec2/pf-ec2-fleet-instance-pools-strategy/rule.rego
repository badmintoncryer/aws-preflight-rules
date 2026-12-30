package cdk_preflight

import rego.v1

# 文書とスキーマは lowest-price と lowestPrice の両方を認めるが、maintain と request の EC2 フリートは lowest-price だとこの項目を拒否する（2026-12-30 実測。instant は通る。戦略を省いても通る）。
_pf_fip_paths := {
	"AWS::EC2::EC2Fleet": "Properties.SpotOptions",
	"AWS::EC2::SpotFleet": "Properties.SpotFleetRequestConfigData",
}

violation contains make_diag_full("pf-ec2-fleet-instance-pools-strategy", "ERROR", name,
	sprintf("%s.InstancePoolsToUseCount", [path]),
	sprintf("InstancePoolsToUseCount is set with AllocationStrategy %s; only lowestPrice spreads over a set number of pools", [s]),
	"Remove InstancePoolsToUseCount, or use lowestPrice",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_SpotOptionsRequest.html") if {
	some type, path in _pf_fip_paths
	some name in resources_of_type(type)
	o := _pf_doc(name, path)
	_pf_doc_set(o, "InstancePoolsToUseCount")
	s := object.get(o, "AllocationStrategy", null)
	is_string(s)
	not s in {"lowest-price", "lowestPrice"}
}

violation contains make_diag_full("pf-ec2-fleet-instance-pools-strategy", "ERROR", name,
	"Properties.SpotOptions.AllocationStrategy",
	"InstancePoolsToUseCount is set with AllocationStrategy lowest-price; a maintain or request fleet takes it only with the spelling lowestPrice",
	"Write lowestPrice",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_SpotOptionsRequest.html") if {
	some name in resources_of_type("AWS::EC2::EC2Fleet")
	o := _pf_doc(name, "Properties.SpotOptions")
	_pf_doc_set(o, "InstancePoolsToUseCount")
	object.get(o, "AllocationStrategy", null) == "lowest-price"
	_pf_lit(name, "Properties.Type") in {"maintain", "request"}
}
