package cdk_preflight

import rego.v1

_pf_fhmp_bad contains [name, path, i, "JsonParsingEngine"] if {
	some [name, path, i, t, pr] in _pf_fhlib_procs
	t == "MetadataExtraction"
	_pf_fhmp_no_jq(pr)
}

_pf_fhmp_bad contains [name, path, i, "MetadataExtractionQuery"] if {
	some [name, path, i, t, pr] in _pf_fhlib_procs
	t == "MetadataExtraction"
	_pf_fhlib_lacks_param(pr, "MetadataExtractionQuery")
}

_pf_fhmp_no_jq(pr) if _pf_fhlib_lacks_param(pr, "JsonParsingEngine")

# An intrinsic parameter value is unknowable, so stay quiet.
_pf_fhmp_no_jq(pr) if {
	vs := _pf_fhlib_params(pr, "JsonParsingEngine")
	count(vs) > 0
	every v in vs {
		is_string(v)
		v != "JQ-1.6"
	}
}

violation contains make_diag_full("pf-firehose-processor-metadata-params", "ERROR", name,
	sprintf("%s.ProcessingConfiguration.Processors.%d.Parameters", [path, i]),
	sprintf("a MetadataExtraction processor needs %s; the stream create fails with \"MetaDataExtraction JSON Parsing Engine has to be one of JQ-1.6\"", [k]),
	"Give the processor MetadataExtractionQuery and JsonParsingEngine: JQ-1.6",
	"https://docs.aws.amazon.com/firehose/latest/dev/dynamic-partitioning-partitioning-keys.html") if {
	some [name, path, i, k] in _pf_fhmp_bad
}
