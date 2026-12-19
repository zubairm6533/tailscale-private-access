resource "aws_db_instance" "demo" {
  identifier        = "${var.project_name}-db"
  engine            = "postgres"
  engine_version    = var.db_engine_version
  instance_class    = var.db_instance_class
  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = var.db_name
  username = "postgres"

  # AWS generates the master password and keeps it in Secrets Manager.
  # No password appears in this code, in variables or in the Terraform state.
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.database.id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period      = 1
  auto_minor_version_upgrade   = true
  performance_insights_enabled = false

  # Demo settings so that `terraform destroy` cleans everything up.
  skip_final_snapshot = true
  deletion_protection = false
  apply_immediately   = true

  tags = { Name = "${var.project_name}-db" }
}
