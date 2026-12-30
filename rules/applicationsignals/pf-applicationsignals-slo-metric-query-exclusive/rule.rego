package cdk_preflight

import rego.v1

# MetricDataQuery は CloudWatch のアラームと同じ形だが、SLO には 4 か所ある。
_pf_aslo_paths := {
	"Properties.Sli.SliMetric.MetricDataQueries",
	"Properties.RequestBasedSli.RequestBasedSliMetric.TotalRequestCountMetric",
	"Properties.RequestBasedSli.RequestBasedSliMetric.MonitoredRequestCountMetric.GoodCountMetric",
	"Properties.RequestBasedSli.RequestBasedSliMetric.MonitoredRequestCountMetric.BadCountMetric",
}

violation contains make_diag_full("pf-applicationsignals-slo-metric-query-exclusive", "ERROR", name,
	sprintf("%s.%d", [path, i]),
	"the metric query sets both MetricStat and Expression; it takes one of them",
	"Keep MetricStat for a metric, or Expression for math over other queries",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-applicationsignals-servicelevelobjective.html") if {
	some name in resources_of_type("AWS::ApplicationSignals::ServiceLevelObjective")
	some path in _pf_aslo_paths
	l := _pf_ll_raw(name, path)
	is_array(l)
	some i, m in l
	_pf_doc_set(m, "MetricStat")
	_pf_doc_set(m, "Expression")
}
