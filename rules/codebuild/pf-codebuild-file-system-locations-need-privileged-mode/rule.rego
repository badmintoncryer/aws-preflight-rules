package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-codebuild-file-system-locations-need-privileged-mode", "ERROR", name,
	"Properties.Environment.PrivilegedMode",
	"FileSystemLocations mounts a file system into the build container, which needs the privileged Docker daemon; CreateProject fails with \"Privileged Mode has to be set for projects with File System Locations\"",
	"Set Environment.PrivilegedMode to true, or drop FileSystemLocations",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-properties-codebuild-project-projectfilesystemlocation.html") if {
	some name in resources_of_type("AWS::CodeBuild::Project")
	_pf_unconditional_list(name, "Properties.FileSystemLocations")
	count(flatten_list(name, "Properties.FileSystemLocations")) > 0
	_pf_codebuildlib_env(name)

	# resolve() reads the default of a parameter; a parameter without one, or with
	# AllowedValues that hold true, may be true.
	not _pf_codebuildlib_true(resolve(name, "Properties.Environment.PrivilegedMode"))
	not _pf_unknown(name, "Properties.Environment.PrivilegedMode")
	not _pf_cbfslpm_allows_true(name)
}

_pf_cbfslpm_allows_true(name) if {
	some v in _pf_ll_raw(name, "Properties.Environment.PrivilegedMode").__enum
	_pf_codebuildlib_true(v)
}
