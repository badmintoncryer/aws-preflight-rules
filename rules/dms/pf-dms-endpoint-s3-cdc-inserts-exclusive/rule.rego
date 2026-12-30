package cdk_preflight

import rego.v1

# 片方が false なら通る。両方 true のときだけ拒否される。
violation contains make_diag_full("pf-dms-endpoint-s3-cdc-inserts-exclusive", "ERROR", name,
	"Properties.S3Settings.CdcInsertsAndUpdates",
	"CdcInsertsOnly and CdcInsertsAndUpdates are both true",
	"Set only one of CdcInsertsOnly and CdcInsertsAndUpdates to true",
	"https://docs.aws.amazon.com/dms/latest/APIReference/API_S3Settings.html") if {
	some name in resources_of_type("AWS::DMS::Endpoint")
	_pf_lit(name, "Properties.S3Settings.CdcInsertsOnly") == true
	_pf_lit(name, "Properties.S3Settings.CdcInsertsAndUpdates") == true
}
