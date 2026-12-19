# Evidence

Put the proof that the solution works here. One file per check in `docs/validation.md`.

Suggested names:

| File | Shows |
|---|---|
| `01-tailscale-status.txt` | `tailscale status` with the connector, tagged |
| `02-admin-console-routes.png` | Machines page: connector, Subnets badge, route approved |
| `03-validate-on.txt` | `validate.sh` output with Tailscale on (all PASS) |
| `04-validate-off.txt` | Same with Tailscale off (FAIL on route and TCP) |
| `05-psql-query.txt` | `select * from customers` over Tailscale |
| `06-salesforce-restricted.png` | Login History: Restricted IP |
| `07-salesforce-success.png` | Login History: Success from the Elastic IP |
| `08-salesforce-access-denied.png` | Access Denied after turning Tailscale off |

## Redact before you save

Remove or cover: AWS account IDs, email addresses, your home or office public IP, the database password (never display it), API keys or tokens, and any company or employer names. Keep raw, unredacted captures in `evidence/raw/` (git-ignored), and commit only the redacted copies.
