# Private access with Tailscale: a SaaS app and a database, reachable only through the tailnet

A small, reproducible environment that shows two common customer problems solved with one Tailscale node:

1. **A SaaS app (Salesforce) that only accepts logins coming through Tailscale.** The app allowlists a single fixed IP, and Tailscale's *app connector* makes approved users' traffic leave from it.
2. **A private PostgreSQL database with no public IP**, reachable only by tailnet members, through a *subnet router*.

Tailnet used for this submission: given in the Greenhouse submission form (kept out of this public repo because the tailnet's name contains a personal email address).

## Contents

- [What I built](#what-i-built)
- [Why this use case](#why-this-use-case)
- [Architecture](#architecture)
- [Prerequisites and assumptions](#prerequisites-and-assumptions)
- [Setup and deployment](#setup-and-deployment)
- [How to validate that it works](#how-to-validate-that-it-works)
- [Cost and cleanup](#cost-and-cleanup)
- [Security: no secrets in this repository](#security-no-secrets-in-this-repository)
- [What worked well](#what-worked-well)
- [What was difficult or surprising](#what-was-difficult-or-surprising)
- [What I would do differently with more time](#what-i-would-do-differently-with-more-time)
- [AI assistance](#ai-assistance)
- [Repository layout](#repository-layout)

## What I built

One small EC2 instance (the **connector**) runs Tailscale as both an app connector and a subnet router.

- **Salesforce (Developer Edition org):** a restricted profile accepts logins only from the connector's Elastic IP. A user on Tailscale logs in normally. The same user with the correct password but without Tailscale is refused with *Restricted IP*. Turning Tailscale off mid-session ends access on the next request.
- **Private database:** an Amazon RDS PostgreSQL instance in private subnets with no public IP and no internet route. Its security group trusts only the connector. Tailnet members reach it on port 5432 through the connector; nobody else can.
- **Terraform** builds the VPC, connector, database, security groups, the single-use join key and the tailnet policy. Salesforce is configured by hand (documented in `docs/salesforce-setup.md`).

## Why this use case

Two requests Solutions Engineers hear constantly:

- *"Our SaaS vendor lets us restrict logins to an IP range, but our people work from everywhere and their IPs change."* The usual answers are a VPN to buy and operate, or an ever-growing allowlist. With an app connector you allowlist **one** address and let identity decide who may use it.
- *"Developers need to reach a database, but we do not want it on the internet."* The usual answers are a bastion host, a VPN gateway, or a public database behind an IP allowlist. Each adds something to patch, pay for, or attack.

Both reduce to the same idea: **traffic enters a Tailscale tunnel and leaves from a trusted place.** That makes a small demo that is easy to explain to technical and non-technical audiences, and it maps to clear business value (see [docs/business-value.md](docs/business-value.md)).

## Architecture

```mermaid
flowchart LR
  on["Laptop or server<br/>Tailscale ON"]
  off["Same laptop<br/>Tailscale OFF"]
  subgraph vpc["AWS VPC 10.20.0.0/16 (private)"]
    conn["Connector (EC2, Elastic IP)<br/>app connector + subnet router"]
    db[("RDS PostgreSQL<br/>no public IP")]
    conn -->|"tcp 5432 only"| db
  end
  sf["Salesforce<br/>Login IP Range = Elastic IP"]
  on ==>|"encrypted tunnel"| conn
  conn -->|"leaves as the Elastic IP: login Success"| sf
  off -.->|"no route to the database"| db
  off -.->|"login refused: Restricted IP"| sf
  linkStyle 0,1,2 stroke:#1a9c3e,stroke-width:3px,color:#1a7f37
  linkStyle 3,4 stroke:#d93025,stroke-width:2px,stroke-dasharray:6 4,color:#d93025
  classDef good fill:#e8f5e9,stroke:#1a9c3e,color:#14532d
  classDef bad fill:#fdecea,stroke:#d93025,color:#7f1d1d
  classDef res fill:#eef2f7,stroke:#64748b,color:#1e293b
  class on,conn good
  class off bad
  class db,sf res
```

**How to read it.** Green lines are connections that work. Red dotted lines are connections that are refused on purpose.

**In plain words**

- A signed-in employee can use Salesforce and read the customer database. Nothing else on the network is open to them.
- The same person without Tailscale, or an outsider, gets nothing: Salesforce refuses the login and the database cannot be found.
- One small server does two jobs. There is no VPN gateway, no bastion host and no open firewall port to look after.

**For engineers**

1. **Green, tunnel.** The client sends traffic into an encrypted WireGuard tunnel to the connector. The connector is a tagged node (`tag:sf-connector`) that works as both an app connector and a subnet router.
2. **Green, Salesforce.** Salesforce traffic leaves from the connector's Elastic IP, the only address in the Salesforce profile's Login IP Range.
3. **Green, database.** The connector forwards database traffic to the private subnet and rewrites the source to its own private IP, which is the only source the database security group accepts. The tailnet policy allows tcp/5432 to the VPC and nothing else.
4. **Red, Tailscale off.** There is no route to a private address and the database has no public IP. Salesforce sees the user's own IP and refuses the login with Restricted IP.
5. **Also blocked, Tailscale on.** Port 22 on the connector's private address is denied by the policy, even for signed-in users. SSH to the connector works only by its Tailscale name, through Tailscale SSH.

How traffic flows, step by step, and the layers of protection are in [docs/architecture.md](docs/architecture.md). In short:

- **Salesforce:** device DNS for Salesforce names goes to the connector, which learns the IPs and advertises a `/32` route per address. Traffic goes through the tunnel and leaves from the Elastic IP, the only address Salesforce allows.
- **Database:** the connector advertises the VPC range. The device sends traffic for it into the tunnel. The connector forwards it and rewrites the source to its private IP, which is the only source the database security group accepts.

### Access control

| Layer | Control |
|---|---|
| Tailnet policy | Deny by default. The connector is tagged `tag:sf-connector`. Members may reach their own devices, use the connector for internet-bound app traffic, reach the connector on tcp 22 (Tailscale SSH) and tcp/udp 53 (DNS), and reach `10.20.0.0/16` on **tcp/5432 only**. Policy `tests` make Tailscale refuse to save the policy if it ever becomes more open. Shown with a before and after test: [before](evidence/10-before-allow-all-port22.txt), [after](evidence/11-after-least-privilege-port22.txt) |
| Network | The database lives in private subnets with no internet route and no public IP |
| Firewall | Database security group allows 5432 only from the connector's security group |
| SaaS | Salesforce profile Login IP Range, enforced on every request |
| Credentials | Database password generated by AWS and kept in Secrets Manager |

## Prerequisites and assumptions

- An **AWS account** you are allowed to create resources in, with credentials configured locally (for example `aws configure sso`). Region `us-east-2`. I deployed to my own personal AWS account, using a dedicated IAM user whose access keys were set up with `aws configure` (stored in my home folder, never in the repo).
- A **Tailscale account** (the free plan is enough) and permission to edit the policy file. Use a demo tailnet: by default Terraform **replaces** the tailnet policy (see `manage_tailnet_policy`).
- **Terraform 1.5 or newer**, the AWS CLI, `jq`, and `psql` on a tailnet device.
- A **Salesforce Developer Edition** org (free) with an admin who stays on an unrestricted profile.
- One client device with Tailscale installed and signed in to the same tailnet.
- Assumes a demo scale: one connector, one single-AZ database, least-privilege policy grants with policy tests (see [Hardening](docs/hardening-next-steps.md) for what is still open).

## Setup and deployment

### 1. Create a Tailscale credential for Terraform (do not save it in a file)

1. Tailscale admin console > Settings > Keys > **Generate access token**. Set a short expiry (7 days).
2. Export it in your terminal session only:

```bash
export TAILSCALE_API_KEY="paste-token-here"        # bash / zsh
```
```powershell
$env:TAILSCALE_API_KEY = "paste-token-here"        # PowerShell
```

Revoke the token when you are finished. (A scoped OAuth client is preferable long term.)

### 2. Configure and deploy

```bash
git clone <this-repo-url> && cd tailscale-private-access
cp terraform/terraform.tfvars.example terraform/terraform.tfvars   # git-ignored; set demo_user to your Tailscale login to turn on the policy tests
make init
make plan
make apply        # about 10 minutes; the database is the slow part
```

Terraform prints `connector_public_ip`, `db_endpoint` and `db_secret_arn`.

### 3. Configure Salesforce (manual)

Follow [docs/salesforce-setup.md](docs/salesforce-setup.md), using `connector_public_ip` as the Login IP Range.

### 4. Load the demo data

Fetch the password into your shell (see [docs/validation.md](docs/validation.md)), then:

```bash
psql "host=<db_endpoint> port=5432 dbname=demo_db user=postgres sslmode=require" -f scripts/seed.sql
```

## How to validate that it works

Run from a tailnet device. Every check has an *on* and an *off* result.

```bash
DB_HOST=<db_endpoint> ./scripts/validate.sh        # Tailscale ON: all PASS
tailscale down
DB_HOST=<db_endpoint> ./scripts/validate.sh        # Tailscale OFF: route and TCP checks FAIL
tailscale up
```

Tested in this deployment: `validate.ps1` from a Windows 10 machine outside AWS, plus the manual checks saved in `evidence/`. `validate.sh` was not run against this deployment.

Then the Salesforce checks (Restricted IP with Tailscale off, Success with it on, Access Denied when you turn it off mid-session, which I tested on the earlier build of the same design). Full procedure and expected output: [docs/validation.md](docs/validation.md). Captured evidence: [evidence/](evidence/). Files: [DNS, route and TCP check with Tailscale on](evidence/01-tailscale-on.txt), [database query result](evidence/02-query-tailscale-on.txt), [the same checks with Tailscale off](evidence/03-tailscale-off.txt), [Salesforce route on](evidence/04-salesforce-route-on.txt) and [off](evidence/05-salesforce-route-off.txt), [Salesforce Login History, redacted](evidence/06-salesforce-login-history.png), [Tailscale machines page](evidence/07-machines.png) and [approved routes](evidence/08-routes.png), [the connector's Elastic IP](evidence/09-connector-public-ip.txt), and the before and after policy test ([before](evidence/10-before-allow-all-port22.txt), [after](evidence/11-after-least-privilege-port22.txt)). `YOUR-ORG` in evidence files 04 and 05 is deliberate: I replaced my Salesforce org name before committing.

## Cost and cleanup

Roughly USD 1 to 2 per day while running (t3.micro, db.t4g.micro, Elastic IP, storage). Remove everything when done:

```bash
make destroy
```

`make destroy` also resets the tailnet policy to Tailscale's default (`reset_policy_on_destroy`). It does not remove the connector's entry from the Machines page, so delete that by hand. Then revoke the Tailscale API token and remove the Login IP Range and test user in Salesforce.

## Security: no secrets in this repository

- No passwords, keys or tokens are in the code. The database password is generated by AWS (`manage_master_user_password`) and never appears in code, variables or state.
- The Tailscale credential and AWS credentials come from environment variables or the AWS credential chain.
- The instance joins with a **single-use, one-hour, pre-approved, tagged** key. It is consumed on first use, so it has no value afterwards. It exists only in local, git-ignored state and the instance's user-data.
- `.gitignore` blocks state files, `*.tfvars`, keys and `.env` files. `scripts/check-no-secrets.sh` scans files **and the whole git history** and runs in CI. Run `make scan` before every push.

## What worked well

- Splitting the problem into "one node, two jobs" kept the story simple to explain.
- Testing every claim with an on/off contrast (Restricted IP vs Success; timeout vs query result) made the proof obvious to non-technical viewers.
- Salesforce session settings plus the Login IP Range gave an honest "access ends immediately" demonstration (tested on the earlier build of this design).
- Generated database credentials meant there was never a password to hide.
- Building and testing everything by hand first meant I knew what "working" looked like before I ran any Terraform.
- Reading the `terraform plan` output carefully before the first apply caught a boot-order problem: the connector had no public IP until the Elastic IP attached, so its boot script could have failed.
- Testing from a separate Windows 10 machine outside AWS gave clear evidence: the same hostname and private address, but a different network path and result with Tailscale on and off.

## What was difficult or surprising

- The app connector's learned routes live in the same list as static routes. A careless `tailscale set --advertise-routes=...` would have replaced about 100 learned Salesforce addresses, so I read the existing list first and appended to it.
- On Windows, `nslookup` ignores Tailscale's split DNS rules, which made a working setup look broken. `Resolve-DnsName` and `Find-NetRoute` showed the truth. A domain-joined VM with hard-coded DNS also behaved differently from a clean machine.
- Salesforce IP restrictions are **per profile**, "trusted IP ranges" do **not** block anyone, and the login error for a blocked IP is the same generic message as a wrong password. Login History says *Restricted IP*.
- Without "Enforce login IP ranges on every request", an existing session kept working after Tailscale was turned off.
- A default allow-all grant in the policy hides whether the more specific grants are correct. My first version kept it, so the "only tcp/5432" claim was not actually enforced. When I audited the policy file against what this README claimed, I removed it, added policy `tests`, and showed the change with a before and after test on a port the AWS firewall never sees.
- Overlapping network ranges (every default AWS VPC is `172.31.0.0/16`) matter as soon as a second network is added, so this project uses a dedicated `10.20.0.0/16`.
- The first real `terraform apply` failed on something that `validate` and `plan` cannot catch: Tailscale rejected the join key's description because it contained brackets. The database and network had already been created, so the second apply only created the missing three resources.
- The database's hostname resolves to its private address from anywhere, so the only thing that changed between a working and a failed connection was the network route, not DNS.
- The database takes about eight minutes to create, while everything else takes seconds.

## What I would do differently with more time

- Tighten what is still broad (see [docs/hardening-next-steps.md](docs/hardening-next-steps.md)): the auto-approval of `0.0.0.0/0` for the connector tag, and the shared API token.
- Run two connectors in different availability zones.
- Remove the bootstrap key entirely with workload identity federation, or deliver it through Secrets Manager.
- Use a remote, encrypted Terraform state backend.
- Automate the Salesforce profile and IP range with Salesforce metadata so the whole demo is code.
- Multi-AZ database, VPC Flow Logs and Tailscale log streaming.
- Add device posture checks and tie access to SSO groups.

## AI assistance

I used **Claude (Anthropic)** throughout this project.

**What I used it for**
- Explaining concepts as I went: IP forwarding, subnet routers versus app connectors, SNAT, Salesforce Login IP Ranges, RDS and KMS options.
- Drafting the SSH hardening steps, the tailnet policy, the Terraform code, the cloud-init template, the validation scripts and the documentation, which I then ran and edited.
- Interpreting command output and screenshots while troubleshooting.
- Producing diagrams and the talk track for the walkthrough.

**What I did myself**
- Built and tested the working environment by hand first (AWS, Tailscale, Salesforce, both validation paths) and only then wrote Terraform.
- Ran every command and made every console change myself.
- Created a dedicated IAM user and a short-lived Tailscale API token for Terraform, and kept both out of the repo.
- Ran `terraform init`, `fmt`, `validate`, `plan` and `apply` myself, read the plan, and fixed the two problems described below.
- Verified the result from a separate Windows 10 machine on my own network: with Tailscale on, the private database answered; with it off, the connection timed out. Verified Salesforce the same way using Login History.
- Checked every screenshot and text file for personal details before committing, and ran the secret scanner before every push.
- Replaced the allow-all grant with least-privilege grants and policy tests, then checked that the database, Salesforce and Tailscale SSH to the connector still worked.

**Where the AI was wrong, incomplete or misleading**
- It first said the default allow-all grant made the internet-access grant redundant. That was wrong: a separate grant is needed for the app connector's internet traffic.
- It told me not to read anything into the Salesforce edge name in a DNS answer, then corrected itself: it was evidence that the lookup was not going through the connector.
- It suggested `nslookup` as a test; on Windows that ignores the split DNS rules and was misleading. I switched to `Resolve-DnsName`.
- It pointed me into the Aurora wizard (about USD 175 a month minimum) when I wanted plain RDS PostgreSQL.
- It said the free tier would probably apply; I had to check my own account because that is not guaranteed.
- It wrote and documented a policy that kept an allow-all grant, so the README said "only tcp/5432" while the policy did not enforce it. I only noticed when I re-checked each README claim against the policy file. The fix (least-privilege grants plus policy tests) was drafted by the AI and proven by me with a before and after test.
- Its first least-privilege proposal left out the port 22 grant that Tailscale SSH needs, so it would have broken SSH. The corrected version is in the policy, and I tested SSH to the connector.
- The first version of `validate.ps1` printed its results out of order, never showed the TCP result, and listed machine owners. I found this only by running it, and it was rewritten.
- The AI could not run Terraform, so the Terraform code was written without being executed. I ran it myself and found two problems:
  - The connector was launched without a public IP, so its boot script could have run before the Elastic IP attached. I added a temporary public IP at launch (`associate_public_ip_address = true`).
  - The Tailscale join key's description contained brackets, which the Tailscale API rejected with a 400 error on the first apply. I removed them.

I verified behaviour by testing it, not by trusting the text.

## Repository layout

```
.
├── README.md
├── Makefile                      make init | plan | apply | destroy | scan | preflight
├── terraform/                    VPC, connector, database, security groups, Tailscale key and policy
│   └── templates/                cloud-init for the connector
├── policy/policy.hujson.tftpl    tailnet policy as code
├── scripts/                      validate.sh, validate.ps1, seed.sql, check-no-secrets.sh
├── docs/                         architecture, validation, Salesforce setup, business value, hardening
├── evidence/                     redacted proof that it works
└── .github/workflows/ci.yml      fmt, validate and secret scan on every push
```
