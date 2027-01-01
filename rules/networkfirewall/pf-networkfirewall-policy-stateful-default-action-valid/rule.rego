package cdk_preflight

import rego.v1

# StatefulDefaultActions is a plain string array in the schema. The service
# takes these values, case-sensitively (measured 2026-12-13, CreateFirewallPolicy
# DryRun with STRICT_ORDER: the first six below are accepted one at a time; aws:pass,
# aws:drop, aws:reject_strict, AWS:DROP_STRICT and drop_strict answer
# "StatefulDefaultActions has invalid action, parameter: [<value>], context:
# StatefulDefaultActions"). The drop form of the two *_to_server values was accepted
# on 2027-01-01, and a deployed template has the alert form. Which of them may be combined is
# pf-networkfirewall-policy-stateful-default-one-drop / -compatible.
# AWS adds forms of the four (*_app_layer, *_app_layer_to_server), so a suffix passes.
_pf_nfwpsdv_valid(a) if regex.match(`^aws:(drop|alert)_(strict|established)(_[a-z_]+)?$`, a)

violation contains make_diag_full("pf-networkfirewall-policy-stateful-default-action-valid", "ERROR", name,
	"Properties.FirewallPolicy.StatefulDefaultActions",
	sprintf("StatefulDefaultActions names %s, which is not a stateful default action; CreateFirewallPolicy answers \"StatefulDefaultActions has invalid action, parameter: [%s], context: StatefulDefaultActions\"", [concat(", ", bad), bad[0]]),
	"Use aws:drop_strict or aws:drop_established (at most one drop action), optionally with aws:alert_strict or aws:alert_established, or the *_app_layer forms of those; aws:pass and aws:drop are stateless actions and have no stateful default counterpart (passing is what happens when no drop action is set)",
	"https://docs.aws.amazon.com/network-firewall/latest/developerguide/suricata-rule-evaluation-order.html") if {
	some name in resources_of_type("AWS::NetworkFirewall::FirewallPolicy")
	acts := object.get(_pf_nfwlib_fp(name), "StatefulDefaultActions", null)
	is_array(acts)

	# Under DEFAULT_ACTION_ORDER (also the default) any StatefulDefaultActions
	# is refused for the rule order first ("StatefulDefaultActions has invalid
	# rule order, parameter: [DEFAULT_ACTION_ORDER]", measured 2026-12-13 with
	# aws:drop and aws:drop_strict alike): that is
	# pf-networkfirewall-policy-stateful-default-strict-order.
	_pf_nfwlib_policy_rule_order(name) == "STRICT_ORDER"
	bad := [a |
		some a in acts
		_pf_is_lit(a)
		not _pf_nfwpsdv_valid(a)
	]
	count(bad) > 0
}
