# Usage

## Portainer Deployment (Production)

Deploy via `stack-definition.yml` in Portainer. With no arguments, the image's entrypoint (`bin/run`) runs a loop that:

1. Checks if the wildcard certificate needs renewal
2. Fetches a new cert via certbot + Cloudflare DNS if needed
3. Uploads it to 1Password
4. Waits `CHECK_INTERVAL` seconds (default 1 hour), then repeats

The container runs forever with `restart: unless-stopped`, and stops promptly on `docker stop`.

## Plain `docker run` (one container per domain)

Each container manages one wildcard cert (`*.DOMAIN` + `DOMAIN`). To cover several hosts, e.g. `*.host1.example.com`, run one container per host with its own volumes:

```bash
export CLOUDFLARE_API_TOKEN=... OP_SERVICE_ACCOUNT_TOKEN=... CERTBOT_EMAIL=you@example.com OP_VAULT=Certificates

HOST=host1.example.com
NAME=certbot-${HOST%%.*}

docker run -d --name "$NAME" --restart unless-stopped \
  -e DOMAIN="$HOST" -e CERTBOT_EMAIL -e CLOUDFLARE_API_TOKEN -e OP_SERVICE_ACCOUNT_TOKEN -e OP_VAULT \
  -v "$NAME-data:/etc/letsencrypt" -v "$NAME-work:/tmp/certbot-work" -v "$NAME-logs:/tmp/certbot-logs" \
  davidsiaw/localdevbot
```

Each host gets its own 1Password item, `<host> wildcard certs`, created on first upload. Leave `OP_ITEM_NAME` unset, or containers sharing a vault will overwrite each other's item.

## Local Testing

```bash
cp .env.example .env
docker volume create certbot-data && docker volume create certbot-work && docker volume create certbot-logs
docker compose -f stack-definition.yml up -d
```

### View logs

```bash
# Follow logs in real-time
docker compose -f stack-definition.yml logs -f certbot

# View last 100 lines
docker compose -f stack-definition.yml logs --tail=100 certbot
```

## Manual Operations

Pass an operation as the container command to run it once instead of looping:

```bash
docker compose -f stack-definition.yml run --rm certbot <operation>
```

See [Operations](operations.md) for details on each command.
