provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = var.project_name
      ManagedBy = "terraform"
    }
  }
}

# Authentication comes from environment variables, never from code:
#   TAILSCALE_API_KEY                                   (simplest: short-lived access token)
#   or TAILSCALE_OAUTH_CLIENT_ID + TAILSCALE_OAUTH_CLIENT_SECRET
# tailnet = "-" means "the tailnet that owns the credential".
provider "tailscale" {
  tailnet = var.tailnet
}
