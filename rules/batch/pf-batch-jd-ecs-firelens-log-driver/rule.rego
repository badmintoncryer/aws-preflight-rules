package cdk_preflight

import rego.v1

# Re-aimed 2026-09-12: the documented "one container has to run as root" is
# not what RegisterJobDefinition checks — it asks for the awsfirelens driver.
# A container that uses the driver, or may use it: the driver, its LogConfiguration or
# the container is only known at deploy time.
_pf_bjefl_maybe(x) if _pf_ll_marker(x)

_pf_bjefl_maybe(x) if _pf_ll_marker(_pf_oval(x, "LogConfiguration"))

_pf_bjefl_maybe(x) if {
	d := _pf_oval(_pf_oval(x, "LogConfiguration"), "LogDriver")
	not _pf_bjefl_other(d)
}

_pf_bjefl_other(d) if {
	_pf_batch_lit(d)
	d != "awsfirelens"
}

violation contains make_diag_full("pf-batch-jd-ecs-firelens-log-driver", "ERROR", name,
	"Properties.EcsProperties.TaskProperties",
	"the task element configures Firelens but no container uses the awsfirelens log driver (\"When a firelensConfiguration object is specified, at least one container has to be configured with the awsfirelens log driver\")",
	"Send one container's logs through LogConfiguration.LogDriver: awsfirelens",
	"https://docs.aws.amazon.com/batch/latest/userguide/multi-container-jobs.html") if {
	some name in resources_of_type("AWS::Batch::JobDefinition")
	some t in _pf_batch_ecs_tasks(name)
	cs := object.get(t.value, "Containers", [])
	some c in cs
	_pf_batch_ohas(c, "FirelensConfiguration")
	count([1 | some x in cs; _pf_bjefl_maybe(x)]) == 0
}
