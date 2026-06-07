variable "aws_region" {
  default = "us-east-1"
}

variable "instance_type" {
  default = "t2.micro"
}

variable "ami_id" {
  default = "ami-0c02fb55956c7d316"
  description = "Amazon Linux 2023 x86_64"
}

variable "key_name" {
  default = "minecraft-key"
}
