package cdk_preflight

import rego.v1

_pf_ddbname_bad contains [name, n] if {
	some t in {"AWS::DynamoDB::Table", "AWS::DynamoDB::GlobalTable"}
	some name in resources_of_type(t)
	n := resolve(name, "Properties.TableName")
	is_string(n)
	not regex.match(`^[a-zA-Z0-9_.-]{1,255}$`, n)
	not _pf_ddbname_arn(t, n)
}

# CreateTable also takes the ARN of the table to create.
_pf_ddbname_arn("AWS::DynamoDB::Table", n) if {
	regex.match(`^arn:[a-z-]+:dynamodb:[a-z0-9-]+:[0-9]{12}:table/[a-zA-Z0-9_.-]{1,255}$`, n)
}

# For a GlobalTable the ARN has rules of its own, below.
_pf_ddbname_arn("AWS::DynamoDB::GlobalTable", n) if _pf_ddbname_arn("AWS::DynamoDB::Table", n)

violation contains make_diag_full("pf-dynamodb-table-name-format", "ERROR", name,
	"Properties.TableName",
	sprintf("TableName '%s' of a global table is an ARN of another account; the create fails with \"Access is denied\"", [n]),
	"Use the name of the table instead of its ARN",
	"https://docs.aws.amazon.com/amazondynamodb/latest/APIReference/API_CreateTable.html") if {
	some name in resources_of_type("AWS::DynamoDB::GlobalTable")
	n := resolve(name, "Properties.TableName")
	is_string(n)
	_pf_ddbname_arn("AWS::DynamoDB::GlobalTable", n)
	split(n, ":")[4] != data.cdk_preflight.deploy_account
}

violation contains make_diag_full("pf-dynamodb-table-name-format", "ERROR", name,
	"Properties.TableName",
	sprintf("TableName '%s' is rejected: DynamoDB accepts only letters, numbers, underscore, dot and hyphen, up to 255 characters", [n]),
	"Rename the table using [a-zA-Z0-9_.-] within 255 characters",
	"https://docs.aws.amazon.com/amazondynamodb/latest/APIReference/API_CreateTable.html") if {
	some [name, n] in _pf_ddbname_bad
}

# WARN: with the ARN of its own account and Region as the name, the create succeeds
# in a stack without tags and fails in one with tags. A template does not show the
# tags of its stack (both measured 2027-01-01, us-east-1). An ARN of another Region was
# not measured and is not reported.
violation contains make_diag_full("pf-dynamodb-table-name-format", "WARN", name,
	"Properties.TableName",
	sprintf("TableName '%s' of a global table is an ARN; in a stack with tags the create fails with \"Provided Arn is not a DynamoDB resource arn\"", [n]),
	"Use the name of the table instead of its ARN",
	"https://docs.aws.amazon.com/amazondynamodb/latest/APIReference/API_CreateTable.html") if {
	some name in resources_of_type("AWS::DynamoDB::GlobalTable")
	n := resolve(name, "Properties.TableName")
	is_string(n)
	_pf_ddbname_arn("AWS::DynamoDB::GlobalTable", n)
	not _pf_ddbname_elsewhere(n)
}

_pf_ddbname_elsewhere(n) if split(n, ":")[3] != data.cdk_preflight.deploy_region

_pf_ddbname_elsewhere(n) if split(n, ":")[4] != data.cdk_preflight.deploy_account
