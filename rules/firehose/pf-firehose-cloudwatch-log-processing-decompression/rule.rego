package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-firehose-cloudwatch-log-processing-decompression", "ERROR", name,
	sprintf("%s.ProcessingConfiguration.Processors.%d", [path, i]),
	"a CloudWatchLogProcessing processor has no Decompression processor beside it; the stream create fails with \"CloudWatchLogProcessingProcessor can only be enabled with DecompressionProcessor\"",
	"Add a Decompression processor to the same processing configuration",
	"https://docs.aws.amazon.com/firehose/latest/APIReference/API_Processor.html") if {
	some [name, path, i, t, _] in _pf_fhlib_procs
	t == "CloudWatchLogProcessing"

	# A processor whose Type is an intrinsic could be the Decompression one.
	count([j | some [nm, p, j, tt, _] in _pf_fhlib_procs; nm == name; p == path; _pf_fhcwd_maybe(tt)]) == 0
}

_pf_fhcwd_maybe(t) if t == "Decompression"

_pf_fhcwd_maybe(t) if not _pf_fhlib_lit(t)
