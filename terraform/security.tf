# ---- Connector security group -------------------------------------------
# No inbound rules are required. Tailscale connects outbound. The optional UDP
# rule only lets peers connect directly instead of through a relay.
resource "aws_security_group" "connector" {
  name_prefix = "${var.project_name}-connector-"
  description = "Tailscale connector"
  vpc_id      = aws_vpc.main.id

  lifecycle {
    create_before_destroy = true
  }

  tags = { Name = "${var.project_name}-connector" }
}

resource "aws_vpc_security_group_egress_rule" "connector_all" {
  security_group_id = aws_security_group.connector.id
  description       = "Allow all outbound traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "connector_udp" {
  count             = var.allow_direct_udp ? 1 : 0
  security_group_id = aws_security_group.connector.id
  description       = "Tailscale direct connections"
  ip_protocol       = "udp"
  from_port         = 41641
  to_port           = 41641
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "connector_ssh" {
  for_each          = toset(var.ssh_ingress_cidrs)
  security_group_id = aws_security_group.connector.id
  description       = "Optional break-glass OpenSSH"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = each.value
}

# ---- Database security group ---------------------------------------------
# The only allowed source is the connector's security group, on 5432.
resource "aws_security_group" "database" {
  name_prefix = "${var.project_name}-db-"
  description = "Private PostgreSQL"
  vpc_id      = aws_vpc.main.id

  lifecycle {
    create_before_destroy = true
  }

  tags = { Name = "${var.project_name}-db" }
}

resource "aws_vpc_security_group_ingress_rule" "db_from_connector" {
  security_group_id            = aws_security_group.database.id
  description                  = "PostgreSQL from the Tailscale connector only"
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  referenced_security_group_id = aws_security_group.connector.id
}
