# Operations

The app supports five operations via CLI:

```bash
docker compose -f stack-definition.yml run --rm certbot <operation>
```

## renew

Request a new wildcard certificate from Let's Encrypt and upload it to 1Password.

```bash
docker compose -f stack-definition.yml run --rm certbot renew
```

This is the default operation — it runs automatically every hour in the container loop.

**What it does:**
1. Writes Cloudflare credentials to `/tmp/cf.ini`
2. Runs `certbot certonly --dns-cloudflare` for `*.domain` + `domain`
3. Reads the resulting cert files from `/etc/letsencrypt/live/<domain>/`
4. Uploads them to 1Password

**Note:** A new cert is only requested when the existing one is within 30 days of expiry (or none exists). Otherwise the existing cert is re-uploaded. Use `force-renew` to bypass this.

## upload

Upload existing certificates from `/etc/letsencrypt` to 1Password without re-fetching.

```bash
docker compose -f stack-definition.yml run --rm certbot upload
```

Useful if certs were obtained outside this tool and you want to import them.

## list

List the certificate (API Credential) items in the 1Password vault, with their last-updated time.

```bash
docker compose -f stack-definition.yml run --rm certbot list
```

Output format:
```
=== Certificates in 1Password ===
  - example.com wildcard certs (updated: 2026-06-20T05:41:19Z)
=== Done ===
```

## revoke

Revoke existing certificates via Let's Encrypt.

```bash
docker compose -f stack-definition.yml run --rm certbot revoke
```

This revokes the cert at `/etc/letsencrypt/live/<domain>/fullchain.pem` and removes it from Let's Encrypt's database.

## force-renew

Request a new certificate even if the current one is not yet due for renewal, then upload it to 1Password.

```bash
docker compose -f stack-definition.yml run --rm certbot force-renew
```
