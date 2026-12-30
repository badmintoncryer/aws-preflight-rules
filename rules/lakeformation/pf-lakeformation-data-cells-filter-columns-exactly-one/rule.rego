package cdk_preflight

import rego.v1

# スキーマはどちらも任意としている。
violation contains make_diag_full("pf-lakeformation-data-cells-filter-columns-exactly-one", "ERROR", name,
	"Properties.ColumnNames",
	"the filter has neither ColumnNames nor ColumnWildcard",
	"Add ColumnNames, or ColumnWildcard for all columns",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-lakeformation-datacellsfilter.html") if {
	some name in resources_of_type("AWS::LakeFormation::DataCellsFilter")
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, "ColumnNames")
	_pf_doc_unset(p, "ColumnWildcard")
}

violation contains make_diag_full("pf-lakeformation-data-cells-filter-columns-exactly-one", "ERROR", name,
	"Properties.ColumnWildcard",
	"the filter has both ColumnNames and ColumnWildcard",
	"Keep only one of ColumnNames and ColumnWildcard",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-lakeformation-datacellsfilter.html") if {
	some name in resources_of_type("AWS::LakeFormation::DataCellsFilter")
	p := _pf_doc(name, "Properties")
	_pf_doc_set(p, "ColumnNames")
	_pf_doc_set(p, "ColumnWildcard")
}
