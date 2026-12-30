package cdk_preflight

import rego.v1

# 初期化の速さは、スナップショットから作るボリュームにだけ意味がある。
violation contains make_diag_full("pf-ecs-volume-initialization-rate-needs-snapshot", "ERROR", name,
	sprintf("Properties.VolumeConfigurations.%d.ManagedEBSVolume.VolumeInitializationRate", [i]),
	"VolumeInitializationRate is set on a volume that is not created from a snapshot",
	"Add SnapshotId, or remove VolumeInitializationRate",
	"https://docs.aws.amazon.com/AmazonECS/latest/APIReference/API_ServiceManagedEBSVolumeConfiguration.html") if {
	some name in resources_of_type("AWS::ECS::Service")
	l := _pf_ll_raw(name, "Properties.VolumeConfigurations")
	is_array(l)
	some i, c in l
	v := object.get(c, "ManagedEBSVolume", null)
	_pf_doc_set(v, "VolumeInitializationRate")
	_pf_doc_unset(v, "SnapshotId")
}
