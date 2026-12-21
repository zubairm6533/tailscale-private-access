# Hardening and next steps

The working demo favours clarity. These are the changes I would make for a real customer.

## 1. Least-privilege grants (done and tested)

The first version kept the default allow-all grant. Because grants add together, that made every narrower grant meaningless. It has been removed. The policy now allows only:

- members to their own devices,
- internet-bound traffic through the connector (the app connector),
- the connector on tcp 22 (Tailscale SSH) and tcp/udp 53 (DNS),
- `10.20.0.0/16` on tcp/5432.

`tests` and `sshTests` in `policy/policy.hujson.tftpl` must pass, or Tailscale refuses to save the policy. They are only rendered when `demo_user` is set in `terraform.tfvars`.

**Evidence.** With the allow-all grant, a TCP connection through the tunnel to port 22 on the connector's private address succeeded ([evidence/10](../evidence/10-before-allow-all-port22.txt)). With the new grants the same test fails ([evidence/11](../evidence/11-after-least-privilege-port22.txt)). The AWS security group never sees that traffic, so only the tailnet policy can explain the difference.

**Tested after the change:** database query, Salesforce Success with Tailscale on and Restricted IP with it off, and Tailscale SSH to the connector.

**Not tested:** a second tailnet user, and what happens if the connector's DNS port changes. The first version of this proposal left out the port 22 grant that Tailscale SSH needs, which would have broken SSH.

## 2. Narrow the route approval

`0.0.0.0/0` and `::/0` in `autoApprovers` let the connector advertise any route without review. They are needed so the app connector's learned addresses are approved automatically. In production, review which routes the connector may advertise, and keep the connector tag owned by a small group.

The same entries would also approve an exit-node advertisement from this tag. The connector does not advertise one and only tailnet admins can assign the tag, but a compromised connector could advertise one. Salesforce's addresses change often, so they cannot simply be pinned. Mitigations: keep the tag owner list small, require device approval, and watch the admin audit log.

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
