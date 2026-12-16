terraform {
  required_version = ">= 1.7, < 2.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "aws_region" {
  description = "AWS region for the assignment."
  type        = string
  default     = "us-east-1"
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project = "terraform-assignment-3"
    }
  }
}

data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_vpc" "lab" {
  cidr_block           = "10.30.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "assignment-3-vpc"
  }
}

resource "aws_subnet" "lab" {
  count = 2

  vpc_id                  = aws_vpc.lab.id
  cidr_block              = cidrsubnet(aws_vpc.lab.cidr_block, 8, count.index + 1)
  availability_zone       = sort(data.aws_availability_zones.available.names)[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name = "assignment-3-private-${count.index + 1}"
  }
}

resource "aws_security_group" "ec2" {
  name        = "assignment-3-ec2"
  description = "EC2 lab instance with no inbound access"
  vpc_id      = aws_vpc.lab.id
}

resource "aws_security_group" "rds" {
  name        = "assignment-3-rds"
  description = "Private MySQL access from the lab EC2 security group"
  vpc_id      = aws_vpc.lab.id
}

resource "aws_vpc_security_group_ingress_rule" "mysql" {
  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = aws_security_group.ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
}

resource "aws_vpc_security_group_egress_rule" "mysql" {
  security_group_id            = aws_security_group.ec2.id
  referenced_security_group_id = aws_security_group.rds.id
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
}

resource "aws_instance" "lab" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.lab[0].id
  vpc_security_group_ids      = [aws_security_group.ec2.id]
  associate_public_ip_address = false

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
  }

  tags = {
    Name = "assignment-3-ec2"
  }
}

resource "aws_db_subnet_group" "lab" {
  name       = "terraform-assignment-3"
  subnet_ids = aws_subnet.lab[*].id
}

resource "aws_db_instance" "mysql" {
  identifier                  = "terraform-assignment-3-mysql"
  engine                      = "mysql"
  engine_version              = "8.4"
  instance_class              = "db.t4g.micro"
  allocated_storage           = 20
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = "assignment3"
  username                    = "labadmin"
  manage_master_user_password = true
  db_subnet_group_name        = aws_db_subnet_group.lab.name
  vpc_security_group_ids      = [aws_security_group.rds.id]
  publicly_accessible         = false
  multi_az                    = false
  backup_retention_period     = 0
  skip_final_snapshot         = true
}

resource "aws_s3_bucket" "lab" {
  bucket_prefix = "tf-assignment-3-"
}

resource "aws_s3_bucket_public_access_block" "lab" {
  bucket                  = aws_s3_bucket.lab.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

output "ec2_instance_id" {
  value = aws_instance.lab.id
}

output "rds_instance_identifier" {
  value = aws_db_instance.mysql.identifier
}

output "s3_bucket_name" {
  value = aws_s3_bucket.lab.id
}
