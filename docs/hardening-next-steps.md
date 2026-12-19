# Hardening and next steps

The working demo favours clarity. These are the changes I would make for a real customer.

## 1. Replace the allow-all grant with least privilege

The tested policy keeps the default allow-all grant. **The version below is a proposal I have not yet tested.** Try it on a demo tailnet and re-run all validation checks (Salesforce, database, Tailscale SSH) before relying on it. Keep a copy of the working policy so you can revert.

```hujson
"grants": [
  // members can reach their own devices
  {"src": ["autogroup:member"], "dst": ["autogroup:self"], "ip": ["*"]},
  // app connector: internet-bound traffic and DNS to the connector
  {"src": ["autogroup:member"], "dst": ["autogroup:internet"], "ip": ["*"]},
  {"src": ["autogroup:member"], "dst": ["tag:sf-connector"], "ip": ["tcp:53", "udp:53"]},
  // subnet router: PostgreSQL only
  {"src": ["autogroup:member"], "dst": ["10.20.0.0/16"], "ip": ["tcp:5432"]},
],
```

The app connector also answers DNS over a DNS-over-HTTPS port on the connector. If Salesforce stops resolving after removing the allow-all grant, that port is the first thing to check.

## 2. Narrow the route approval

`0.0.0.0/0` and `::/0` in `autoApprovers` let the connector advertise any route without review. They are needed so the app connector's learned addresses are approved automatically. In production, review which routes the connector may advertise, and keep the connector tag owned by a small group.

## 3. Remove the single point of failure

Run two connectors with the same tag in different availability zones so traffic can fail over.

## 4. Keep identity and sign-in strong

Tailscale complements single sign-on and multi-factor authentication. It does not replace them. Add device posture checks.

## 5. Secrets

- Today the join key is single-use, expires in an hour and sits in local Terraform state (git-ignored) and instance user-data. Move it to AWS Secrets Manager or Parameter Store, or use workload identity federation so no key exists at all.
- Use a remote, encrypted Terraform state backend (S3 with locking) instead of local state.
- Rotate the Tailscale API token used by Terraform, or use a scoped OAuth client.

## 6. Resilience and visibility

Multi-AZ database, VPC Flow Logs, CloudWatch alarms, and Tailscale log streaming to a SIEM.

## 7. Overlapping networks

Every default AWS VPC is `172.31.0.0/16`. Two such networks cannot both be advertised as is. Use non-overlapping ranges (this project uses `10.20.0.0/16`) or Tailscale 4via6 subnet routing.

## 8. Automate the Salesforce side

Deploy the profile and Login IP Range with Salesforce metadata (Salesforce CLI) so the whole demo is reproducible from code.
