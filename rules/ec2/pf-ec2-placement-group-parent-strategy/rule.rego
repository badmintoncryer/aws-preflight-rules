package cdk_preflight

import rego.v1

# 親にできるのは precision-time のグループ。親の種類は、同じテンプレートにあるときだけ見える。
violation contains make_diag_full("pf-ec2-placement-group-parent-strategy", "ERROR", name,
	"Properties.ParentGroupId",
	"ParentGroupId is set on a spread placement group; only cluster groups can be linked",
	"Remove ParentGroupId, or use the cluster strategy",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-placementgroup.html") if {
	some name in resources_of_type("AWS::EC2::PlacementGroup")
	p := _pf_doc(name, "Properties")
	object.get(p, "Strategy", null) == "spread"
	_pf_doc_set(p, "ParentGroupId")
}

violation contains make_diag_full("pf-ec2-placement-group-parent-strategy", "ERROR", name,
	"Properties.ParentGroupId",
	sprintf("ParentGroupId points at %s, which is a cluster placement group itself", [parent]),
	"Point ParentGroupId at a precision-time placement group",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-placementgroup.html") if {
	some name in resources_of_type("AWS::EC2::PlacementGroup")
	g := object.get(_pf_doc(name, "Properties"), "ParentGroupId", null)
	is_object(g)
	parent := g.__ref
	parent in resources_of_type("AWS::EC2::PlacementGroup")
	_pf_lit(parent, "Properties.Strategy") == "cluster"
}
