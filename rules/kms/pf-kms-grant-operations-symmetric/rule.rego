package cdk_preflight

import rego.v1

_pf_kmsgr_other := {"Sign", "Verify", "GetPublicKey", "GenerateMac", "VerifyMac", "DeriveSharedSecret"}

_pf_kmsgr_is(key, path, _) if not _pf_raw_present(key, path)

_pf_kmsgr_is(key, path, v) if _pf_lit(key, path) == v

violation contains make_diag_full("pf-kms-grant-operations-symmetric", "ERROR", name, sprintf("Properties.Operations.%d", [i]),
	sprintf("%s is not an operation of key %s, a symmetric encryption key; CreateGrant fails with \"Operations [%s] are not supported when creating a grant for a symmetric KMS key\"", [op, key, op]),
	"Grant Encrypt, Decrypt, GenerateDataKey and the like, or point KeyId at a key with the matching KeyUsage", "https://docs.aws.amazon.com/kms/latest/APIReference/API_CreateGrant.html") if {
	some name in resources_of_type("AWS::KMS::Grant")
	key := resolve(name, "Properties.KeyId")
	key in resources_of_type("AWS::KMS::Key")
	_pf_kmsgr_is(key, "Properties.KeySpec", "SYMMETRIC_DEFAULT")
	_pf_kmsgr_is(key, "Properties.KeyUsage", "ENCRYPT_DECRYPT")
	some i, _ in resolve(name, "Properties.Operations")
	op := _pf_lit(name, sprintf("Properties.Operations.%d", [i]))
	op in _pf_kmsgr_other
}
