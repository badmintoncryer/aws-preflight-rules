package cdk_preflight

import rego.v1

_pf_fhcwv_bad(pr) if _pf_fhlib_lacks_param(pr, "DataMessageExtraction")

_pf_fhcwv_bad(pr) if {
	vs := _pf_fhlib_params(pr, "DataMessageExtraction")
	count(vs) > 0
	every v in vs {
		is_string(v)
		not lower(v) in {"true", "false"}
	}
}

violation contains make_diag_full("pf-firehose-cloudwatch-log-processing-value", "ERROR", name,
	sprintf("%s.ProcessingConfiguration.Processors.%d.Parameters", [path, i]),
	"a CloudWatchLogProcessing processor needs DataMessageExtraction set to True or False; the stream create fails with \"Invalid parameter value for DataMessageExtraction. Allowed values are True and False.\"",
	"Add a DataMessageExtraction parameter whose value is True or False",
	"https://docs.aws.amazon.com/firehose/latest/APIReference/API_ProcessorParameter.html") if {
	some [name, path, i, t, pr] in _pf_fhlib_procs
	t == "CloudWatchLogProcessing"
	_pf_fhcwv_bad(pr)
}
