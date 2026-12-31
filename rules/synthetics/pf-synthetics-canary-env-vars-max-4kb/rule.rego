package cdk_preflight

import rego.v1

# The service adds up the deployed values, so a reference counts as an empty string:
# the lower bound of the size, not the length of the marker that stands for it.
violation contains make_diag_full("pf-synthetics-canary-env-vars-max-4kb", "ERROR", name,
	"Properties.RunConfig.EnvironmentVariables",
	sprintf("RunConfig.EnvironmentVariables encodes to at least %v bytes of JSON; the total size of a canary's environment variables cannot exceed 4 KB, and no single property carries the sum", [s]),
	"Move the bulk out of the environment (an S3 object or a Secrets Manager secret the script reads)",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-properties-synthetics-canary-runconfig.html") if {
	some name in resources_of_type("AWS::Synthetics::Canary")
	s := _pf_json_size_min(_pf_synlib_env(name))
	s > 4096
}
