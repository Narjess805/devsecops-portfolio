import pulumi
import pulumi_aws as aws

bucket = aws.s3.Bucket("pulumi-dev-bucket",
    bucket="pulumi-dev-bucket",
    force_destroy=True)

pulumi.export("bucket_name", bucket.bucket)
