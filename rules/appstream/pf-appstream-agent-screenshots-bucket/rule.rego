package cdk_preflight

import rego.v1

# スキーマは S3BucketArn を任意としている。
violation contains make_diag_full("pf-appstream-agent-screenshots-bucket", "ERROR", name,
	"Properties.AgentAccessConfig.S3BucketArn",
	"ScreenshotsUploadEnabled is true but there is no S3BucketArn to upload to",
	"Add S3BucketArn, or turn the upload off",
	"https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-appstream-stack.html") if {
	some name in resources_of_type("AWS::AppStream::Stack")
	_pf_lit(name, "Properties.AgentAccessConfig.ScreenshotsUploadEnabled") == true
	c := _pf_doc(name, "Properties.AgentAccessConfig")
	_pf_doc_unset(c, "S3BucketArn")
}
