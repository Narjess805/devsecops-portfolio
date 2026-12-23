terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region                      = "us-east-1"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
  endpoints {
    ec2 = "http://localhost:4566"
    sts = "http://localhost:4566"
  }
}

resource "aws_key_pair" "tp" {
  key_name   = "tp-key"
  public_key = file("${path.module}/.ssh/id_ed25519.pub")
}

resource "aws_security_group" "web" {
  #checkov:skip=CKV_AWS_382:Sortie necessaire pour installer les paquets
  #checkov:skip=CKV_AWS_24:Lab local Floci
  #checkov:skip=CKV_AWS_260:Lab local Floci
  name        = "tp-web"
  description = "SSH et HTTP"

  dynamic "ingress" {
    for_each = [22, 80]
    content {
      description = "Entree port ${ingress.value}"
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  egress {
    description = "Sortie Internet"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "server" {
  #checkov:skip=CKV_AWS_135:Instance conteneur Floci
  #checkov:skip=CKV_AWS_8:Instance conteneur Floci
  #checkov:skip=CKV_AWS_126:Instance conteneur Floci
  #checkov:skip=CKV2_AWS_41:Instance conteneur Floci
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }
  ami                    = "ami-ubuntu2204"
  instance_type          = "t3.medium"
  key_name               = aws_key_pair.tp.key_name
  vpc_security_group_ids = [aws_security_group.web.id]
  tags                   = { Name = "tp-server" }
}

output "instance_id" {
  value = aws_instance.server.id
}
