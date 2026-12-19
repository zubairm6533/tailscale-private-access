# Business value: how I would explain this to someone new to Tailscale

## The 30-second version

"Today a company has to choose between exposing its systems to the internet and hoping passwords hold, or running VPN gear that people dislike and IT has to maintain. With Tailscale, your most sensitive systems are invisible to everyone except the right people on the right devices. In this demo, a CRM only accepts logins that arrive through one approved door, and a database has no public address at all. The setup is one small server and one policy file."

## The problem, in business terms

- **Risk.** Stolen passwords are the common way in. IBM's Cost of a Data Breach Report 2025 puts the global average breach at about USD 4.44 million (USD 10.22 million in the United States) and about 241 days to identify and contain.
- **Cost.** VPN appliances, gateway servers and bastion hosts have to be bought, patched, monitored and scaled.
- **Time.** Every new hire, contractor or leaver is a ticket: firewall rule, VPN account, IP allowlist change.
- **Speed.** Engineers wait for access to staging and production data.

## How the demo maps to that

| Pain | What the demo shows |
|---|---|
| A stolen CRM password is enough to get in | Correct password from the wrong place is refused (Restricted IP) |
| People's IPs change, allowlists rot | Allowlist **one** stable address, the connector's. People come and go; the address does not |
| Databases exposed "behind a password" | No public IP at all; unreachable unless on the tailnet |
| Leaver still has access | Turning off the device's Tailscale access ends the Salesforce session on the next request |

## Compared with the usual approaches

| Approach | Typical drawback | With Tailscale |
|---|---|---|
| Traditional VPN | Central gateway to buy, size and patch; all-or-nothing network access; users must connect manually | Mesh with identity-based rules; a short rule says who reaches what; no central bottleneck for device-to-device traffic |
| Bastion host | An internet-facing server to harden and monitor; shared keys | No inbound ports; Tailscale SSH uses tailnet identity |
| Exposed port with a password | Visible to scanners; brute-force and credential-stuffing target | Not exposed; invisible from the internet |
| Manual firewall rules and IP allowlists | A change request per person; stale ranges | One tag and one policy file |

## Questions I would ask a customer

1. How do people reach internal systems and SaaS apps today, and how many access tickets does that create each month?
2. How long does it take to give a new hire access, and to remove a leaver?
3. Which databases or admin tools are reachable from the internet right now, even behind a password?
4. What do you spend on VPN or bastion tooling, and how many hours does your team spend maintaining it?

## ROI method (illustrative: replace the numbers with the customer's)

For a 50-person company, assumed: VPN service USD 10 per user per month, 6 admin hours a month at USD 60 per hour, versus Tailscale at USD 8 per user per month list price and about 1 admin hour a month.

- Today: 50 x 10 x 12 = 6,000 plus 6 x 60 x 12 = 4,320, total **10,320** a year.
- With Tailscale: 50 x 8 x 12 = 4,800 plus 1 x 60 x 12 = 720, total **5,520** a year.
- Saving: **4,800** a year (about 47 percent), before counting reduced breach risk.

These inputs are examples to show the method, not measured results. Pricing changes: check tailscale.com/pricing.

## Sources

- IBM, Cost of a Data Breach Report 2025: https://www.ibm.com/reports/data-breach
- Tailscale pricing: https://tailscale.com/pricing
- Tailscale customer stories (customer-reported figures): https://tailscale.com/customers
