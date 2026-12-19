output "connector_public_ip" {
  description = "Elastic IP of the connector. Put this in the Salesforce Login IP Range."
  value       = aws_eip.connector.public_ip
}

output "connector_private_ip" {
  description = "Private IP of the connector inside the VPC."
  value       = aws_instance.connector.private_ip
}

output "vpc_cidr" {
  description = "Range advertised to the tailnet by the subnet router."
  value       = var.vpc_cidr
}

output "db_endpoint" {
  description = "Private DNS name of the database. Resolves to a private IP only."
  value       = aws_db_instance.demo.address
}

output "db_port" {
  value = aws_db_instance.demo.port
}

output "db_name" {
  value = var.db_name
}

output "db_secret_arn" {
  description = "Secrets Manager secret that holds the generated master password."
  value       = aws_db_instance.demo.master_user_secret[0].secret_arn
}
