package cdk_preflight

import rego.v1

# What each requirement of the policy misses. A character of another alphabet may count as one of these, so such a password is not judged
_pf_cogpw_missing := {
	"RequireSymbols": `^[A-Za-z0-9]+$`,
	"RequireNumbers": `^[^0-9]+$`,
	"RequireUppercase": `^[^A-Z]+$`,
	"RequireLowercase": `^[^a-z]+$`,
}

_pf_cogpw_policy(pool, k) := v if v := _pf_lit(pool, sprintf("Properties.Policies.PasswordPolicy.%s", [k]))

_pf_cogpw_policy(pool, k) := v if {
	not _pf_raw_present(pool, "Properties.Policies.PasswordPolicy")
	v := _pf_cogpw_default(k)
}

_pf_cogpw_default("MinimumLength") := _pf_default("pf-cognito-user-password-policy", "MinimumLength")

_pf_cogpw_default("RequireSymbols") := _pf_default("pf-cognito-user-password-policy", "RequireSymbols")

_pf_cogpw_default("RequireNumbers") := _pf_default("pf-cognito-user-password-policy", "RequireNumbers")

_pf_cogpw_default("RequireUppercase") := _pf_default("pf-cognito-user-password-policy", "RequireUppercase")

_pf_cogpw_default("RequireLowercase") := _pf_default("pf-cognito-user-password-policy", "RequireLowercase")

_pf_cogpw_user contains [name, pool, password] if {
	some name in resources_of_type("AWS::Cognito::UserPoolUser")
	pool := resolve(name, "Properties.UserPoolId")
	pool in resources_of_type("AWS::Cognito::UserPool")
	password := _pf_lit(name, "Properties.Password")
	is_string(password)
	regex.match(`^[ -~]+$`, password)
}

# The password itself stays out of the messages
violation contains make_diag_full("pf-cognito-user-password-policy", "ERROR", name, "Properties.Password",
	sprintf("Password does not meet %s of user pool %s; AdminSetUserPassword fails with \"Password does not conform to policy\"", [k, pool]),
	"Change the password, or the password policy of the pool", "https://docs.aws.amazon.com/cognito/latest/developerguide/managing-users-passwords.html") if {
	some [name, pool, password] in _pf_cogpw_user
	some k, pattern in _pf_cogpw_missing
	_pf_cogpw_policy(pool, k) == true
	regex.match(pattern, password)
}

violation contains make_diag_full("pf-cognito-user-password-policy", "ERROR", name, "Properties.Password",
	sprintf("Password has %d characters, and user pool %s asks for %v; AdminSetUserPassword fails with \"Password not long enough\"", [n, pool, lo]),
	"Use a longer password, or lower MinimumLength of the pool", "https://docs.aws.amazon.com/cognito/latest/developerguide/managing-users-passwords.html") if {
	some [name, pool, password] in _pf_cogpw_user
	lo := _pf_tonum(_pf_cogpw_policy(pool, "MinimumLength"))
	n := count(password)
	n < lo
}
