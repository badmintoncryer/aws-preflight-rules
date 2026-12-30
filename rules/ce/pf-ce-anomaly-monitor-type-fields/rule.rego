package cdk_preflight

import rego.v1

# スキーマは MonitorDimension も MonitorSpecification も任意としているが、型と軸ごとに要・不要が決まっている。
violation contains make_diag_full("pf-ce-anomaly-monitor-type-fields", "ERROR", name,
	"Properties.MonitorSpecification",
	sprintf("MonitorDimension %s has no MonitorSpecification to name the key to watch", [d]),
	"Add MonitorSpecification with the tag or cost category key",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ce-anomalymonitor.html") if {
	some name in resources_of_type("AWS::CE::AnomalyMonitor")
	p := _pf_doc(name, "Properties")
	d := object.get(p, "MonitorDimension", null)
	d in {"TAG", "COST_CATEGORY"}
	_pf_doc_unset(p, "MonitorSpecification")
}

violation contains make_diag_full("pf-ce-anomaly-monitor-type-fields", "ERROR", name,
	"Properties.MonitorSpecification",
	sprintf("MonitorDimension %s takes no MonitorSpecification", [d]),
	"Remove MonitorSpecification, or use a CUSTOM monitor",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ce-anomalymonitor.html") if {
	some name in resources_of_type("AWS::CE::AnomalyMonitor")
	p := _pf_doc(name, "Properties")
	d := object.get(p, "MonitorDimension", null)
	d in {"SERVICE", "LINKED_ACCOUNT"}
	_pf_doc_set(p, "MonitorSpecification")
}

violation contains make_diag_full("pf-ce-anomaly-monitor-type-fields", "ERROR", name,
	"Properties.MonitorDimension",
	"a DIMENSIONAL monitor has no MonitorDimension",
	"Add MonitorDimension",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ce-anomalymonitor.html") if {
	some name in resources_of_type("AWS::CE::AnomalyMonitor")
	p := _pf_doc(name, "Properties")
	object.get(p, "MonitorType", null) == "DIMENSIONAL"
	_pf_doc_unset(p, "MonitorDimension")
}

violation contains make_diag_full("pf-ce-anomaly-monitor-type-fields", "ERROR", name,
	"Properties.MonitorDimension",
	"a CUSTOM monitor has a MonitorDimension; it takes only a MonitorSpecification",
	"Remove MonitorDimension",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ce-anomalymonitor.html") if {
	some name in resources_of_type("AWS::CE::AnomalyMonitor")
	p := _pf_doc(name, "Properties")
	object.get(p, "MonitorType", null) == "CUSTOM"
	_pf_doc_set(p, "MonitorDimension")
	_pf_doc_set(p, "MonitorSpecification")
	object.get(p, "MonitorDimension", null) != "LINKED_ACCOUNT"
}

violation contains make_diag_full("pf-ce-anomaly-monitor-type-fields", "ERROR", name,
	"Properties.MonitorSpecification",
	"a CUSTOM monitor has no MonitorSpecification",
	"Add MonitorSpecification",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ce-anomalymonitor.html") if {
	some name in resources_of_type("AWS::CE::AnomalyMonitor")
	p := _pf_doc(name, "Properties")
	object.get(p, "MonitorType", null) == "CUSTOM"
	_pf_doc_unset(p, "MonitorSpecification")
}
