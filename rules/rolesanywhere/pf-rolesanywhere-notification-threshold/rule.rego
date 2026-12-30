package cdk_preflight

import rego.v1

# スキーマは Threshold を任意としている。
violation contains make_diag_full("pf-rolesanywhere-notification-threshold", "ERROR", name,
	sprintf("Properties.NotificationSettings.%d.Threshold", [i]),
	"the notification setting is enabled but has no Threshold",
	"Add Threshold, the number of days before expiry",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-rolesanywhere-trustanchor.html") if {
	some name in resources_of_type("AWS::RolesAnywhere::TrustAnchor")
	l := _pf_ll_raw(name, "Properties.NotificationSettings")
	is_array(l)
	some i, s in l
	_pf_lit(name, sprintf("Properties.NotificationSettings.%d.Enabled", [i])) == true
	_pf_doc_unset(s, "Threshold")
}
