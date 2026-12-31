package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-firehose-metadata-extraction-dp-only", "ERROR", name,
	sprintf("%s.ProcessingConfiguration.Processors.%d", [path, i]),
	"a MetadataExtraction processor is configured without dynamic partitioning; the stream create fails with \"class com.amazonaws.services.firehose.internal.model.MetadataExtractionProcessor can only be present when Dynamic Partitioning is enabled.\"",
	"Enable DynamicPartitioningConfiguration, or drop the processor",
	"https://docs.aws.amazon.com/firehose/latest/dev/dynamic-partitioning-partitioning-keys.html") if {
	some [name, path, i, t, _] in _pf_fhlib_procs
	t == "MetadataExtraction"
	_pf_fhlib_dp_off(name, path)

	# An Iceberg destination has no dynamic partitioning: there the query
	# names the database and table that a record goes to.
	path != "Properties.IcebergDestinationConfiguration"
}
