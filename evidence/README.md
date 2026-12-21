# Evidence

Everything here was captured from the live deployment. Nothing is mocked.

| File | What it shows |
|---|---|
| 01-tailscale-on.txt | Tailscale on: the database address is reached over the Tailscale interface |
| 02-query-tailscale-on.txt | A SQL query through the tunnel returns the 3 seeded rows |
| 03-tailscale-off.txt | Tailscale off: the same address is unreachable (no route) |
| 04-salesforce-route-on.txt | Salesforce traffic is routed through the connector |
| 05-salesforce-route-off.txt | Without Tailscale, Salesforce traffic takes the normal route |
| 06-salesforce-login-history.png | Salesforce Login History: Success via the connector's Elastic IP, Restricted IP without it |
| 07-machines.png | The connector in the Tailscale Machines page |
| 08-routes.png | The approved routes on the connector |
| 09-connector-public-ip.txt | The connector's Elastic IP, tying it to the Success rows in file 06 |
| 10-before-allow-all-port22.txt | Before: port 22 on the connector reachable over Tailscale (allow-all grant) |
| 11-after-least-privilege-port22.txt | After: the same test fails (least-privilege grants). The AWS firewall is unchanged, so only the policy changed |

## Redaction

I removed or masked: my email and username, my home public IP, the Salesforce org name (shown as `YOUR-ORG`), AWS account IDs and the Secrets Manager ARN. No passwords, keys or tokens were ever captured.
