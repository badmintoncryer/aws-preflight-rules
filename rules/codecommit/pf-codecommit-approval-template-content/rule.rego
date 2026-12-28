package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-codecommit-approval-template-content", "ERROR", name, "Properties.ApprovalRuleTemplateContent",
	sprintf("Version in the content is '%s'; CreateApprovalRuleTemplate fails with \"The provided version for the approval rule template is not valid\"", [v]),
	"Set Version in the content to 2018-11-08", "https://docs.aws.amazon.com/codecommit/latest/APIReference/API_CreateApprovalRuleTemplate.html") if {
	some name in resources_of_type("AWS::CodeCommit::ApprovalRuleTemplate")
	doc := json.unmarshal(_pf_lit(name, "Properties.ApprovalRuleTemplateContent"))
	v := doc.Version
	is_string(v)
	v != "2018-11-08"
}

violation contains make_diag_full("pf-codecommit-approval-template-content", "ERROR", name, "Properties.ApprovalRuleTemplateContent",
	sprintf("Type of a statement in the content is '%s'; CreateApprovalRuleTemplate fails with \"The specified approval rule template type is not valid\"", [t]),
	"Set Type to Approvers", "https://docs.aws.amazon.com/codecommit/latest/APIReference/API_CreateApprovalRuleTemplate.html") if {
	some name in resources_of_type("AWS::CodeCommit::ApprovalRuleTemplate")
	doc := json.unmarshal(_pf_lit(name, "Properties.ApprovalRuleTemplateContent"))
	some st in doc.Statements
	t := st.Type
	is_string(t)
	t != "Approvers"
}
