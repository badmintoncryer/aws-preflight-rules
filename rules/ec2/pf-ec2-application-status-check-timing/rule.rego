package cdk_preflight

import rego.v1

# スキーマは Interval も Timeout もただの整数としている。Interval は今のところ 60 しか選べない。
violation contains make_diag_full("pf-ec2-application-status-check-timing", "ERROR", name,
	"Properties.Timeout",
	sprintf("Timeout is %d; it can be 1 to 30 seconds", [t]),
	"Set Timeout to 30 or less",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-applicationstatuscheck.html") if {
	some name in resources_of_type("AWS::EC2::ApplicationStatusCheck")
	t := _pf_tonum(_pf_lit(name, "Properties.Timeout"))
	t > 30
}

violation contains make_diag_full("pf-ec2-application-status-check-timing", "ERROR", name,
	"Properties.Interval",
	sprintf("Interval is %d; it can only be 60 seconds", [t]),
	"Set Interval to 60, or leave it out",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-applicationstatuscheck.html") if {
	some name in resources_of_type("AWS::EC2::ApplicationStatusCheck")
	t := _pf_tonum(_pf_lit(name, "Properties.Interval"))
	t != 60
}

violation contains make_diag_full("pf-ec2-application-status-check-timing", "ERROR", name,
	"Properties.Timeout",
	sprintf("Timeout is %d; it can be 1 to 30 seconds", [t]),
	"Set Timeout to 1 or more",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-applicationstatuscheck.html") if {
	some name in resources_of_type("AWS::EC2::ApplicationStatusCheck")
	t := _pf_tonum(_pf_lit(name, "Properties.Timeout"))
	t < 1
}
