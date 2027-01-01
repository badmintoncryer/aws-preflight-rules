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

# For a GlobalTable it has to be one of the account and the Region of the stack.
_pf_ddbname_arn("AWS::DynamoDB::GlobalTable", n) if {
	_pf_ddbname_arn("AWS::DynamoDB::Table", n)
	parts := split(n, ":")
	not _pf_ddbname_other(parts[3], "deploy_region")
	not _pf_ddbname_other(parts[4], "deploy_account")
}

_pf_ddbname_other(v, "deploy_region") if v != data.cdk_preflight.deploy_region

_pf_ddbname_other(v, "deploy_account") if v != data.cdk_preflight.deploy_account

violation contains make_diag_full("pf-dynamodb-table-name-format", "ERROR", name,
	"Properties.TableName",
	sprintf("TableName '%s' is rejected: DynamoDB accepts only letters, numbers, underscore, dot and hyphen, up to 255 characters", [n]),
	"Rename the table using [a-zA-Z0-9_.-] within 255 characters",
	"https://docs.aws.amazon.com/amazondynamodb/latest/APIReference/API_CreateTable.html") if {
	some [name, n] in _pf_ddbname_bad
}

# A stack with a tag was refused for this name on 2026-12-31, and a reviewer of the
# enhanced schemas reported a CREATE_COMPLETE for it. What differs is not known.
violation contains make_diag_full("pf-dynamodb-table-name-format", "WARN", name,
	"Properties.TableName",
	sprintf("TableName '%s' of a global table is an ARN; the create may fail with \"Provided Arn is not a DynamoDB resource arn\", as it did in a stack with tags", [n]),
	"Use the name of the table instead of its ARN",
	"https://docs.aws.amazon.com/amazondynamodb/latest/APIReference/API_CreateTable.html") if {
	some name in resources_of_type("AWS::DynamoDB::GlobalTable")
	n := resolve(name, "Properties.TableName")
	is_string(n)
	_pf_ddbname_arn("AWS::DynamoDB::GlobalTable", n)
}
