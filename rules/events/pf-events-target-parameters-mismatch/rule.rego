package cdk_preflight

import rego.v1

# PutTargets rejects a target-type parameter block that does not match the
# target's ARN ("Parameter(s) EcsParameters not supported for target: t1").
# Measured 2026-09-07, events:PutTargets, us-east-1. SqsParameters is
# deliberately absent from the table: it is accepted on any target type.
_pf_evtpm_allowed := {
	"EcsParameters": {"ecs"},
	"KinesisParameters": {"kinesis"},
	"BatchParameters": {"batch"},
	"HttpParameters": {"events", "execute-api"},
	"RedshiftDataParameters": {"redshift", "redshift-serverless"},
	"RunCommandParameters": {"ssm"},
	"SageMakerPipelineParameters": {"sagemaker"},
	"AppSyncParameters": {"appsync"},
}

_pf_evtpm_service(arn) := parts[2] if {
	parts := split(arn, ":")
	count(parts) > 2
}

# The target created by this template: its ARN is known only at deploy time, its service is not.
_pf_evtpm_types := {
	"AWS::SQS::Queue": "sqs",
	"AWS::SNS::Topic": "sns",
	"AWS::Lambda::Function": "lambda",
	"AWS::StepFunctions::StateMachine": "states",
	"AWS::Kinesis::Stream": "kinesis",
	"AWS::KinesisFirehose::DeliveryStream": "firehose",
}

_pf_evtpm_target(arn) := [arn, _pf_evtpm_service(arn)] if is_string(arn)

_pf_evtpm_target(arn) := [id, _pf_evtpm_types[input.resources[id].resourceType]] if id := arn.__ref

# What PutTargets answers. Kinesis and Run Command have a sentence of their own.
_pf_evtpm_answer("KinesisParameters", id) := sprintf("Kinesis Parameters for target %s is invalid.", [id])

_pf_evtpm_answer("RunCommandParameters", id) := sprintf("Parameter RunCommandParameters is not valid for target %s.", [id])

_pf_evtpm_answer(block, id) := sprintf("Parameter(s) %s not supported for target: %s", [block, id]) if {
	not block in {"KinesisParameters", "RunCommandParameters"}
}

violation contains make_diag_full("pf-events-target-parameters-mismatch", "ERROR", name,
	sprintf("Properties.Targets.%d.%s", [t.index, block]),
	sprintf("%s is only valid on a %v target but '%s' points at %s; PutTargets fails with \"%s\"", [block, sort(allowed), tid, arn, _pf_evtpm_answer(block, tid)]),
	sprintf("Remove %s, or point the target at a matching resource", [block]),
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-properties-events-rule-target.html") if {
	some name in resources_of_type("AWS::Events::Rule")
	some t in flatten_list(name, "Properties.Targets")
	is_object(t.value)
	some block, allowed in _pf_evtpm_allowed
	object.get(t.value, block, "__pf_absent") != "__pf_absent"
	# An empty SageMakerPipelineParameters counts as absent; an empty HttpParameters is still rejected (#573).
	not _pf_evtpm_empty(block, t.value[block])
	[arn, service] := _pf_evtpm_target(object.get(t.value, "Arn", null))
	not service in allowed
	tid := object.get(t.value, "Id", "<target>")
}

_pf_evtpm_empty("SageMakerPipelineParameters", v) if v == {}
