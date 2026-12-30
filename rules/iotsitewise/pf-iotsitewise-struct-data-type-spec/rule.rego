package cdk_preflight

import rego.v1

# プロパティはモデルの直下と、複合モデルの中の 2 か所に書ける。
_pf_swds_props(name) := {{"path": sprintf("Properties.AssetModelProperties.%d", [i]), "p": p} |
	l := _pf_ll_raw(name, "Properties.AssetModelProperties")
	is_array(l)
	some i, p in l
} | {{"path": sprintf("Properties.AssetModelCompositeModels.%d.CompositeModelProperties.%d", [i, j]), "p": p} |
	l := _pf_ll_raw(name, "Properties.AssetModelCompositeModels")
	is_array(l)
	some i, c in l
	m := object.get(c, "CompositeModelProperties", null)
	is_array(m)
	some j, p in m
}

violation contains make_diag_full("pf-iotsitewise-struct-data-type-spec", "ERROR", name,
	sprintf("%s.DataTypeSpec", [x.path]),
	"the property has DataType STRUCT but no DataTypeSpec to say which structure",
	"Add DataTypeSpec, such as AWS/ALARM_STATE",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-iotsitewise-assetmodel.html") if {
	some name in resources_of_type("AWS::IoTSiteWise::AssetModel")
	some x in _pf_swds_props(name)
	object.get(x.p, "DataType", null) == "STRUCT"
	_pf_doc_unset(x.p, "DataTypeSpec")
}
