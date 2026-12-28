package cdk_preflight

import rego.v1

_pf_ddbitem(name) := v if {
	v := object.get(input.resources[name].properties, "Item", null)
	_pf_countable_entries(v)
	not _pf_marker(v)
}

_pf_ddbitem(name) := v if {
	v := json.unmarshal(_pf_lit(name, "Properties.Item"))
	is_object(v)
}

_pf_ddbitem_key contains [name, table, k, item] if {
	some name in resources_of_type("AWS::DynamoDB::Item")
	table := resolve(name, "Properties.TableName")
	table in resources_of_type("AWS::DynamoDB::Table")
	item := _pf_ddbitem(name)
	some i, _ in resolve(table, "Properties.KeySchema")
	k := _pf_lit(table, sprintf("Properties.KeySchema.%d.AttributeName", [i]))
}

violation contains make_diag_full("pf-dynamodb-item-key-schema", "ERROR", name, "Properties.Item",
	sprintf("Item has no attribute %s, a key of table %s; PutItem fails with \"Missing the key %s in the item\"", [k, table, k]),
	sprintf("Add %s to Item", [k]), "https://docs.aws.amazon.com/amazondynamodb/latest/APIReference/API_PutItem.html") if {
	some [name, table, k, item] in _pf_ddbitem_key
	not k in object.keys(item)
}

violation contains make_diag_full("pf-dynamodb-item-key-schema", "ERROR", name, "Properties.Item",
	sprintf("%s is of type %s in Item and %s in table %s; PutItem fails with \"Type mismatch for key %s expected: %s actual: %s\"", [k, actual, want, table, k, want, actual]),
	sprintf("Write %s as {\"%s\": ...}", [k, want]), "https://docs.aws.amazon.com/amazondynamodb/latest/APIReference/API_PutItem.html") if {
	some [name, table, k, item] in _pf_ddbitem_key
	some i, _ in resolve(table, "Properties.AttributeDefinitions")
	_pf_lit(table, sprintf("Properties.AttributeDefinitions.%d.AttributeName", [i])) == k
	want := _pf_lit(table, sprintf("Properties.AttributeDefinitions.%d.AttributeType", [i]))
	types := object.keys(item[k])
	count(types) == 1
	some actual in types
	actual in {"S", "N", "B"}
	actual != want
}
