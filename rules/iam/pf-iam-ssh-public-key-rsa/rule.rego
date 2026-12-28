package cdk_preflight

import rego.v1

violation contains make_diag_full("pf-iam-ssh-public-key-rsa", "ERROR", name, "Properties.SSHPublicKeyBody",
	sprintf("SSHPublicKeyBody is an %s key; UploadSSHPublicKey fails with \"Invalid public key uploaded.\"", [kind]),
	"Use an RSA key of at least 2,048 bits (ssh-keygen -t rsa -b 4096)", "https://docs.aws.amazon.com/IAM/latest/APIReference/API_UploadSSHPublicKey.html") if {
	some name in resources_of_type("AWS::IAM::SSHPublicKey")
	k := _pf_lit(name, "Properties.SSHPublicKeyBody")
	some kind in {"ssh-ed25519", "ecdsa-sha2-nistp256"}
	startswith(k, sprintf("%s ", [kind]))
}

# The start of every ssh-rsa key with the usual exponent 65537 and a modulus of 129 bytes, that is 1,024 bits
violation contains make_diag_full("pf-iam-ssh-public-key-rsa", "ERROR", name, "Properties.SSHPublicKeyBody",
	"SSHPublicKeyBody is an RSA key of 1,024 bits; UploadSSHPublicKey fails with \"Invalid body for public key\"",
	"Use an RSA key of at least 2,048 bits (ssh-keygen -t rsa -b 4096)", "https://docs.aws.amazon.com/IAM/latest/APIReference/API_UploadSSHPublicKey.html") if {
	some name in resources_of_type("AWS::IAM::SSHPublicKey")
	k := _pf_lit(name, "Properties.SSHPublicKeyBody")
	startswith(k, "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAgQ")
}
