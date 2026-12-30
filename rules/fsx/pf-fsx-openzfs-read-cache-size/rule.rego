package cdk_preflight

import rego.v1

# スキーマは SizeGiB を任意としている。
violation contains make_diag_full("pf-fsx-openzfs-read-cache-size", "ERROR", name,
	"Properties.OpenZFSConfiguration.ReadCacheConfiguration.SizeGiB",
	"SizingMode is USER_PROVISIONED but there is no SizeGiB",
	"Add SizeGiB",
	"https://docs.aws.amazon.com/fsx/latest/APIReference/API_OpenZFSReadCacheConfiguration.html") if {
	some name in resources_of_type("AWS::FSx::FileSystem")
	c := _pf_doc(name, "Properties.OpenZFSConfiguration.ReadCacheConfiguration")
	object.get(c, "SizingMode", null) == "USER_PROVISIONED"
	_pf_doc_unset(c, "SizeGiB")
}
