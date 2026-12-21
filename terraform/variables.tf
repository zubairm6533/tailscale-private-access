variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-2"
}

variable "project_name" {
  description = "Prefix used to name resources."
  type        = string
  default     = "ts-private-access"
}

variable "tailnet" {
  description = "Tailnet for the Tailscale provider. Use \"-\" for the tailnet that owns the credential."
  type        = string
  default     = "-"
}

variable "vpc_cidr" {
  description = "CIDR of the new VPC. Pick a range that does not overlap other networks you route to."
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Subnet for the Tailscale connector."
  type        = string
  default     = "10.20.0.0/24"
}

variable "private_subnet_cidrs" {
  description = "Two private subnets (different AZs) for the database. They have no route to the internet."
  type        = list(string)
  default     = ["10.20.10.0/24", "10.20.11.0/24"]
}

variable "connector_instance_type" {
  description = "EC2 size for the connector. A t3.micro is plenty for a demo."
  type        = string
  default     = "t3.micro"
}

variable "connector_hostname" {
  description = "Name the connector shows in the Tailscale admin console."
  type        = string
  default     = "ts-connector"
}

variable "connector_tag" {
  description = "Tailscale tag applied to the connector. Policy rules refer to this tag."
  type        = string
  default     = "tag:sf-connector"
}

variable "db_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "db_engine_version" {
  description = "PostgreSQL version for RDS. Use a version available in your region."
  type        = string
  default     = "17"
}

variable "db_name" {
  description = "Name of the initial database (letters, numbers and underscores)."
  type        = string
  default     = "demo_db"
}

variable "allow_direct_udp" {
  description = "Open UDP 41641 to the internet so peers can connect directly (faster). Tailscale also works without it, through relays."
  type        = bool
  default     = true
}

variable "ssh_ingress_cidrs" {
  description = "Optional break-glass: CIDRs allowed to reach OpenSSH (port 22). Leave empty and use Tailscale SSH instead."
  type        = list(string)
  default     = []
}

variable "key_name" {
  description = "Optional existing EC2 key pair name for break-glass OpenSSH. Leave null to use Tailscale SSH only."
  type        = string
  default     = null
}

variable "manage_tailnet_policy" {
  description = "If true, Terraform REPLACES the tailnet policy file with policy/policy.hujson.tftpl. Use a demo tailnet."
  type        = bool
  default     = true
}

variable "salesforce_domains" {
  description = "Domains the app connector should route. Add your own My Domain names here."
  type        = list(string)
  default = [
    "salesforce.com", "*.salesforce.com", "*.my.salesforce.com",
    "*.develop.my.salesforce.com", "force.com", "*.force.com",
    "*.lightning.force.com", "*.develop.lightning.force.com",
    "salesforce-setup.com", "*.salesforce-setup.com",
    "visualforce.com", "*.visualforce.com",
    "documentforce.com", "*.documentforce.com",
  ]
}

variable "demo_user" {
  description = "Tailscale login name (email) used as the source in the policy tests. Set it in terraform.tfvars (git-ignored) so it never appears in the repository. Leave empty to skip the tests."
  type        = string
  default     = ""
}

variable "reset_policy_on_destroy" {
  description = "If true, terraform destroy resets the tailnet policy to Tailscale's default instead of leaving this demo policy behind."
  type        = bool
  default     = true
}
