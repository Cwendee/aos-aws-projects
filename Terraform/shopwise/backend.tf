# S3 backend with DynamoDB state locking
terraform {
  backend "s3" {
    bucket         = "pruddie-terraform-remote-state"
    key            = "shopwise/ec2/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terracorm-state-lock"
    profile        = "cloud-projects"
  }
}