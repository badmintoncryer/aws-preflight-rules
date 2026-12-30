package cdk_preflight

import rego.v1

# 同じゾーンを 2 回書いてもよい。数だけを見る。
violation contains make_diag_full("pf-elasticache-node-group-replica-zones-count", "ERROR", name,
	sprintf("Properties.NodeGroupConfiguration.%d.ReplicaAvailabilityZones", [i]),
	sprintf("ReplicaAvailabilityZones has %d entries but ReplicaCount is %d", [count(z), n]),
	"List one zone for each replica",
	"https://docs.aws.amazon.com/AmazonElastiCache/latest/APIReference/API_NodeGroupConfiguration.html") if {
	some name in resources_of_type("AWS::ElastiCache::ReplicationGroup")
	l := _pf_ll_raw(name, "Properties.NodeGroupConfiguration")
	is_array(l)
	some i, c in l
	n := _pf_onum(c, "ReplicaCount")
	z := object.get(c, "ReplicaAvailabilityZones", null)
	is_array(z)
	every x in z { x != null; not _pf_ll_conditional(x) }
	count(z) != n
}
