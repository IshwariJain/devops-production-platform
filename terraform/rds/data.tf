data "aws_vpc" "main" {
  filter {
    name   = "tag:Name"
    values = ["devops-production-vpc"]
  }
}

data "aws_subnet" "private_a" {
  vpc_id = data.aws_vpc.main.id

  filter {
    name   = "tag:Name"
    values = ["devops-private-subnet-a"]
  }
}

data "aws_subnet" "private_b" {
  vpc_id = data.aws_vpc.main.id

  filter {
    name   = "tag:Name"
    values = ["devops-private-subnet-b"]
  }
}
