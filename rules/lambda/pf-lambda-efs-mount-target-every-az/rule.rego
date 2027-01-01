package cdk_preflight

import rego.v1

_pf_lemta_fix := "Create an EFS mount target in every AZ the function has a subnet in"

_pf_lemta_url := "https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-resource-lambda-function.html"

violation contains make_diag_full("pf-lambda-efs-mount-target-every-az", "ERROR", name,
	"Properties.VpcConfig.SubnetIds",
	sprintf("a subnet in '%v' with no EFS mount target in that AZ; the mount is resolved per availability zone and the create fails with \"EFS mount target for the file system is not available\"", [az]),
	_pf_lemta_fix, _pf_lemta_url) if {
	some name in _pf_lam_fn
	some fs in _pf_lemta_fs(name)
	azs := _pf_lam_mt_azs(fs)
	count(azs) > 0
	cfg := _pf_lam_vpccfg(name)
	some sub in _pf_lam_list(object.get(cfg, "SubnetIds", []))
	az := _pf_lam_subnet_az(sub)
	not az in azs
}

# The file systems behind the access points that the function mounts. Lambda looks
# at the mount targets of these only, so an access point from elsewhere, whose
# mount targets the template does not show, is not judged.
_pf_lemta_fs(name) := {fs |
	some fc in _pf_lam_get(name, "FileSystemConfigs")
	ap := _pf_lam_ref(fc.Arn)
	ap in resources_of_type("AWS::EFS::AccessPoint")
	fs := _pf_lam_ref(_pf_lam_res_props(ap).FileSystemId)
	fs in resources_of_type("AWS::EFS::FileSystem")
}
