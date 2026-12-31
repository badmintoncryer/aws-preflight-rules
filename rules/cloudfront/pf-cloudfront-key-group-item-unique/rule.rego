package cdk_preflight

import rego.v1

_pf_cf_key_group_item_unique_fix := "List each public key once, by the id CloudFront issued for it (Ref of the AWS::CloudFront::PublicKey)"

_pf_cf_key_group_item_unique_url := "https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-resource-cloudfront-keygroup.html"

# CloudFront creates a key group that lists one existing key twice. The measured rejection is of a
# repeated id that no public key has, so an id of the shape CloudFront issues is not judged.
_pf_cf_key_group_item_unique_issued(k) if regex.match(`^K[A-Z0-9]{8,}$`, k)

violation contains make_diag_full("pf-cloudfront-key-group-item-unique", "ERROR", name, "Properties.KeyGroupConfig",
	sprintf("public key %v is listed more than once, and it is not an id CloudFront issues", [k]),
	_pf_cf_key_group_item_unique_fix, _pf_cf_key_group_item_unique_url) if {
	some name in resources_of_type("AWS::CloudFront::KeyGroup")
	cfgv := _pf_cflib_props(name, "KeyGroupConfig")
	its := [i | some i in object.get(cfgv, "Items", []); is_string(i)]
	some k in its
	count([x | some x in its; x == k]) > 1
	not _pf_cf_key_group_item_unique_issued(k)
}
