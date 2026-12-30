package cdk_preflight

import rego.v1

# スキーマはどちらも任意としている。
violation contains make_diag_full("pf-deadline-fleet-instance-types-exclusive", "ERROR", name,
	"Properties.Configuration.ServiceManagedEc2.InstanceCapabilities.ExcludedInstanceTypes",
	"the fleet has both AllowedInstanceTypes and ExcludedInstanceTypes",
	"Keep only one of AllowedInstanceTypes and ExcludedInstanceTypes",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-deadline-fleet.html") if {
	some name in resources_of_type("AWS::Deadline::Fleet")
	c := _pf_doc(name, "Properties.Configuration.ServiceManagedEc2.InstanceCapabilities")
	_pf_doc_set(c, "AllowedInstanceTypes")
	_pf_doc_set(c, "ExcludedInstanceTypes")
}
