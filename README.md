# Assignment 3 Terraform Practice

This lab provisions one Amazon EC2 instance, one Amazon RDS for MySQL instance, and one Amazon S3 bucket. The default region is `us-east-1`. The VPC has two private subnets in separate Availability Zones. The MySQL security group permits port 3306 from the EC2 security group. RDS manages the database password in AWS Secrets Manager. S3 blocks public access.

## Deploy and verify

Use Terraform 1.7 or newer and an authenticated AWS lab account with permissions for the resources in `main.tf`. AWS usage can incur charges.

```powershell
aws sts get-caller-identity
terraform init
terraform fmt -check
terraform validate
terraform plan -out=assignment.tfplan
terraform apply assignment.tfplan
terraform output
```

Capture the successful apply summary and the three outputs. In the AWS console, confirm the matching EC2 instance is running, the RDS MySQL instance is available, and the S3 bucket exists. Keep credentials, state, saved plans, and secret values out of the public repository.

After capturing the evidence and when the lab resources are no longer needed, run `terraform destroy` to review and remove the stack. This disposable database configuration skips the final DB snapshot. The S3 bucket must be empty before Terraform can delete it.
