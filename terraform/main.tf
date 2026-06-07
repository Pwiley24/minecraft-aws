terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Generate a key pair locally for Ansible to use
resource "tls_private_key" "minecraft" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "minecraft" {
  key_name   = var.key_name
  public_key = tls_private_key.minecraft.public_key_openssh
}

# Save the private key locally so Ansible can use it
resource "local_file" "private_key" {
  content         = tls_private_key.minecraft.private_key_pem
  filename        = "${path.module}/../ansible/minecraft-key.pem"
  file_permission = "0600"
}

# Security group
resource "aws_security_group" "minecraft" {
  name        = "minecraft-sg"
  description = "Allow Minecraft and SSH"

  ingress {
    description = "SSH for Ansible"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Minecraft"
    from_port   = 25565
    to_port     = 25565
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# EC2 instance
resource "aws_instance" "minecraft" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.minecraft.key_name
  vpc_security_group_ids = [aws_security_group.minecraft.id]

  tags = {
    Name = "minecraft-server"
  }
}
