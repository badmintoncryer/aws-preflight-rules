package cdk_preflight

import rego.v1

# ENI の説明は、セキュリティグループの説明と同じ文字と長さだけを受け付ける（2026-12-29 と 2026-12-30 に実測）。
violation contains make_diag_full("pf-ec2-eni-description", "ERROR", name,
	"Properties.Description",
	sprintf("Network interface description '%s' is rejected: EC2 allows fewer than 256 characters from the set a-zA-Z0-9. _-:/()#,@[]+=&;{}!$* (apostrophes and non-ASCII text such as Japanese are rejected)", [v]),
	"Write the description in the allowed ASCII set, with at most 255 characters; keep other text in a tag value instead",
	"https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_CreateNetworkInterface.html") if {
	some name in resources_of_type("AWS::EC2::NetworkInterface")
	v := _pf_lit(name, "Properties.Description")
	is_string(v)
	not regex.match(`^[a-zA-Z0-9._ :/()#,@\[\]+=&;{}!$*-]{0,255}$`, v)
}
