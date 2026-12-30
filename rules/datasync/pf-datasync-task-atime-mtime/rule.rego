package cdk_preflight

import rego.v1

# Basic モード（TaskMode の省略時）だけの制約。Enhanced モードは測っていないので、TaskMode を書いたタスクからは降りる。
violation contains make_diag_full("pf-datasync-task-atime-mtime", "ERROR", name,
	"Properties.Options.Atime",
	"Atime is NONE with Mtime PRESERVE; DataSync needs Atime BEST_EFFORT to keep modification times",
	"Set Atime to BEST_EFFORT, or Mtime to NONE",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-datasync-task.html") if {
	some name in resources_of_type("AWS::DataSync::Task")
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, "TaskMode")
	o := _pf_doc(name, "Properties.Options")
	object.get(o, "Atime", null) == "NONE"
	object.get(o, "Mtime", null) == "PRESERVE"
}

violation contains make_diag_full("pf-datasync-task-atime-mtime", "ERROR", name,
	"Properties.Options.Mtime",
	"Atime is BEST_EFFORT with Mtime NONE; DataSync takes the two only together",
	"Set Mtime to PRESERVE, or Atime to NONE",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-datasync-task.html") if {
	some name in resources_of_type("AWS::DataSync::Task")
	p := _pf_doc(name, "Properties")
	_pf_doc_unset(p, "TaskMode")
	o := _pf_doc(name, "Properties.Options")
	object.get(o, "Atime", null) == "BEST_EFFORT"
	object.get(o, "Mtime", null) == "NONE"
}
