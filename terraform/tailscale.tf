# Tailnet policy as code. The file is a template so the VPC CIDR, tag and the
# Salesforce domain list come from variables.
resource "tailscale_acl" "this" {
  count = var.manage_tailnet_policy ? 1 : 0

  acl = templatefile("${path.module}/../policy/policy.hujson.tftpl", {
    connector_tag      = var.connector_tag
    vpc_cidr           = var.vpc_cidr
    salesforce_domains = var.salesforce_domains
  })

  # The tailnet already has a default policy. Without this the apply refuses
  # to replace it. Only use a demo tailnet.
  overwrite_existing_content = true
}

# A single-use, short-lived, pre-approved, tagged key that lets the new instance
# join the tailnet. It is consumed on first use, so it is worthless afterwards.
# It lives in Terraform state (local, git-ignored) and in instance user-data.
resource "tailscale_tailnet_key" "connector" {
  reusable      = false
  ephemeral     = false
  preauthorized = true
  expiry        = 3600
  description   = "${var.project_name} connector bootstrap single use"
  tags          = [var.connector_tag]

  depends_on = [tailscale_acl.this]
}
