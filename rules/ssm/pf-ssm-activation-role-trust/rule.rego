package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-ssm-activation-role-trust", "ERROR", name, "Properties.IamRole",
	sprintf("Role %s does not trust ssm.amazonaws.com; CreateActivation fails with \"Nonexistent role or missing ssm service principal in trust policy\"", [role]),
	"Let ssm.amazonaws.com assume the role (AssumeRolePolicyDocument)", "https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_CreateActivation.html") if {
	some name in resources_of_type("AWS::SSM::Activation")
	id := resolve(name, "Properties.IamRole")
	is_string(id)

	# IamRole takes the name of the role, so it is a Ref here
	role := _pf_iamlib_role_without_service({"__kind": "getatt:Arn", "__ref": id}, "ssm.amazonaws.com")
}
