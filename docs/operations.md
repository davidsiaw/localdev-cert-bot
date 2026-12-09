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

This is the default operation — it runs automatically every `CHECK_INTERVAL` seconds (default 1 hour) in the container loop.

**What it does:**
1. Writes Cloudflare credentials to `/tmp/cf.ini`
2. Runs `certbot certonly --dns-cloudflare` for `*.domain` + `domain`
3. Reads the resulting cert files from `/etc/letsencrypt/live/<domain>/`
4. Uploads them to 1Password, unless 1Password already has this exact cert

**Note:** A new cert is only requested when the existing one is within 30 days of expiry (or none exists). Use `force-renew` to bypass this.

**Upload tracking:** after a successful upload, a fingerprint of the cert and its 1Password destination (vault + item name) is written to `/etc/letsencrypt/localdevbot/<domain>.uploaded`. Later runs skip the upload while it matches, so the item isn't rewritten every hour. A failed upload leaves no marker and is retried on the next run; changing `OP_VAULT`/`OP_ITEM_NAME` also triggers a fresh upload. Use `upload` to force one.

## upload

Upload existing certificates from `/etc/letsencrypt` to 1Password without re-fetching.

```bash
docker compose -f stack-definition.yml run --rm certbot upload
```

Always uploads, regardless of upload tracking. Useful if certs were obtained outside this tool, or the 1Password item was edited or deleted by hand.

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
