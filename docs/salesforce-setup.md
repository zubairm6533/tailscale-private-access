# Salesforce setup (manual)

Salesforce configuration is not part of the Terraform code. These steps use a free Developer Edition org. Terraform prints the address to allow: `terraform output connector_public_ip`.

> **Lockout warning.** Never apply the IP range to the profile of your only administrator. Keep an admin on an unrestricted profile so you can always sign in and undo changes.

## 1. Create a restricted profile and a test user

1. Setup > Users > Profiles. Clone **Standard User**. Name it `Standard User - Tailscale Only`.
2. Setup > Users > Users > New. Create a test user on the cloned profile. Use an email address you can read (a verification code is sent on first login from a new device).

## 2. Add the Login IP Range to the profile

1. Open the cloned profile > **Login IP Ranges** > New.
2. Start IP address and End IP address: the connector's Elastic IP (same value in both).

Login IP Ranges apply **per profile**. Every profile that needs protection needs the range.

## 3. Enforce it on every request

Setup > Session Settings > tick **Enforce login IP ranges on every request**.
This is what turns "access ends when Tailscale is turned off" from a login-time check into a continuous one.

## 4. Verify

Follow checks 5, 6 and 7 in `validation.md`.

## Things worth knowing

- Trusted IP ranges only skip verification codes. They do **not** block anyone. Login IP Ranges on the profile are what block.
- The login error text ("Please check your username and password") is standard. Salesforce does not let you customise it, and it is the same message for a wrong password and a blocked IP. Login History shows the real reason (Restricted IP).
- My Domain login page branding can show a static notice next to the form if you want users to see a hint.
