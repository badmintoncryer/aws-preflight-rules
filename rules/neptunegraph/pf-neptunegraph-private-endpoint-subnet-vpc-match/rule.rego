package cdk_preflight

import rego.v1

# クロスリソース: SubnetIds の各要素が同じテンプレートの AWS::EC2::Subnet なら、その VpcId
# はエンドポイントの VpcId と同じでなければならない。Ref はどちらも論理 ID に解決される
# ので文字列で比べられる。import した subnet ID は解決できないので対象外。
# VpcId はサブネットやセキュリティグループの属性（Fn::GetAtt: [Subnet, VpcId]）でも書ける。
# 論理 ID が違っても同じ VPC なので、参照先の VpcId までたどってから比べる。それ以外の
# リソースの属性（SSM パラメータの Value など）は値が分からないので黙る。
_pf_ngpe_vpc(v) := v if _pf_is_lit(v)

_pf_ngpe_vpc(v) := v if v in resources_of_type("AWS::EC2::VPC")

_pf_ngpe_vpc(v) := t if {
	input.resources[v].resourceType in {"AWS::EC2::Subnet", "AWS::EC2::SecurityGroup"}
	t := resolve(v, "Properties.VpcId")
	_pf_ngpe_vpc_known(t)
}

_pf_ngpe_vpc_known(v) if _pf_is_lit(v)

_pf_ngpe_vpc_known(v) if v in resources_of_type("AWS::EC2::VPC")

violation contains make_diag_full("pf-neptunegraph-private-endpoint-subnet-vpc-match", "ERROR", name,
	sprintf("Properties.SubnetIds.%d", [s.index]),
	sprintf("Subnet %s belongs to VPC %s but the endpoint's VpcId is %s; Neptune Analytics rejects the endpoint at create time", [sref, sv, vpc]),
	"List only subnets of the VPC named in VpcId",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/aws-resource-neptunegraph-privategraphendpoint.html") if {
	some name in resources_of_type("AWS::NeptuneGraph::PrivateGraphEndpoint")
	vpc := _pf_ngpe_vpc(resolve(name, "Properties.VpcId"))
	some s in flatten_list(name, "Properties.SubnetIds")
	sref := resolve(name, sprintf("Properties.SubnetIds.%d", [s.index]))
	is_string(sref)
	input.resources[sref].resourceType == "AWS::EC2::Subnet"
	sv := _pf_ngpe_vpc(resolve(sref, "Properties.VpcId"))
	sv != vpc
}
