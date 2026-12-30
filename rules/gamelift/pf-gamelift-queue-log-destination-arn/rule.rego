package cdk_preflight

import rego.v1

# リテラルの ARN はサービス名で、同じテンプレートの参照は参照先の型で見る。
_pf_glqd_kinds := {
	"S3": {"service": "s3", "type": "AWS::S3::Bucket"},
	"CLOUDWATCH": {"service": "logs", "type": "AWS::Logs::LogGroup"},
	"FIREHOSE": {"service": "firehose", "type": "AWS::KinesisFirehose::DeliveryStream"},
}

_pf_glqd_wrong(a, k) if {
	is_string(a)
	p := split(a, ":")
	p[0] == "arn"
	p[2] != k.service
}

_pf_glqd_wrong(a, k) if {
	is_object(a)
	some _, o in _pf_glqd_kinds
	o.type != k.type
	a.__ref in resources_of_type(o.type)
}

violation contains make_diag_full("pf-gamelift-queue-log-destination-arn", "ERROR", name,
	sprintf("Properties.LogConfiguration.DeliveryDestinations.%d.DestinationArn", [i]),
	sprintf("DestinationArn does not name a destination of the kind LogDestination %s says", [d]),
	"Point DestinationArn at a resource of the kind that LogDestination names",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-gamelift-gamesessionqueue.html") if {
	some name in resources_of_type("AWS::GameLift::GameSessionQueue")
	l := _pf_ll_raw(name, "Properties.LogConfiguration.DeliveryDestinations")
	is_array(l)
	some i, c in l
	d := object.get(c, "LogDestination", null)
	_pf_glqd_wrong(object.get(c, "DestinationArn", null), _pf_glqd_kinds[d])
}
