# Latest Ubuntu 24.04 LTS AMI, from Canonical's public SSM parameter.
data "aws_ssm_parameter" "ubuntu_ami" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_instance" "connector" {
  ami                    = data.aws_ssm_parameter.ubuntu_ami.value
  instance_type          = var.connector_instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.connector.id]
  key_name               = var.key_name


  # Give the instance a temporary public IP at launch so cloud-init can reach the
  # internet straight away. The Elastic IP below replaces it a few seconds later.
  associate_public_ip_address = true

  user_data = templatefile("${path.module}/templates/connector-cloud-init.yaml.tftpl", {
    auth_key = tailscale_tailnet_key.connector.key
    hostname = var.connector_hostname
    tag      = var.connector_tag
    routes   = var.vpc_cidr
  })
  user_data_replace_on_change = true

  # IMDSv2 only, encrypted disk.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 12
  }

  tags = { Name = "${var.project_name}-connector" }

  lifecycle {
    # A newer Ubuntu AMI should not force a rebuild of a running connector.
    ignore_changes = [ami]
  }
}

# A fixed public IP. This is the address the SaaS app (Salesforce) allowlists.
resource "aws_eip" "connector" {
  domain = "vpc"

  tags = { Name = "${var.project_name}-connector" }
}

resource "aws_eip_association" "connector" {
  instance_id   = aws_instance.connector.id
  allocation_id = aws_eip.connector.id
}
