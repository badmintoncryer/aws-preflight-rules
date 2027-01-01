package cdk_preflight

import rego.v1

# The Code of a resolver or function without its comments and strings, where a
# word such as `this` or `try` is not a statement. A template literal goes as a
# whole, with what stands in its ${}.
_pf_appsync_js(name) := regex.replace(code, sprintf(`(?s)//[^\n]*|/\*.*?\*/|'(?:[^'\\\n]|\\.)*'|"(?:[^"\\\n]|\\.)*"|%s(?:[^%s\\]|\\.)*%s`, ["\u0060", "\u0060", "\u0060"]), " ") if {
	code := resolve(name, "Properties.Code")
	is_string(code)
}

# SDL without its comments and descriptions.
_pf_appsync_sdl(s) := regex.replace(s, `(?s)""".*?"""|"(?:[^"\\\n]|\\.)*"|#[^\n]*`, " ")
