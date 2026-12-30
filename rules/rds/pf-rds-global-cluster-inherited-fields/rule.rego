package cdk_preflight

import rego.v1

# 元のクラスターがあるときは、版と暗号化はそこから引き継ぐ。Engine の重なりはエンジンの検査が見る。
violation contains make_diag_full("pf-rds-global-cluster-inherited-fields", "ERROR", name,
	sprintf("Properties.%s", [k]),
	sprintf("%s is set together with SourceDBClusterIdentifier; the global cluster inherits it", [k]),
	"Remove it, and set it on the source cluster",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-rds-globalcluster.html") if {
	some name in resources_of_type("AWS::RDS::GlobalCluster")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "SourceDBClusterIdentifier")
	some k in ["EngineVersion", "StorageEncrypted"]
	_pf_doc_set(p, k)
}
