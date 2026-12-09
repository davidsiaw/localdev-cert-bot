# localdevbot — Automated TLS Certificate Manager

Automated wildcard TLS certificate renewal via Let's Encrypt + Cloudflare DNS, with certificates stored securely in **1Password**.

## Quick Start

```bash
cp .env.example .env
docker volume create certbot-data && docker volume create certbot-work && docker volume create certbot-logs
docker compose -f stack-definition.yml up -d
```

## Documentation

| Doc | Description |
|-----|-------------|
| [Getting Started](docs/getting-started.md) | Prerequisites and setup guide |
| [Configuration](docs/configuration.md) | Environment variables reference |
| [Usage](docs/usage.md) | Running the container and CLI operations |
| [Operations](docs/operations.md) | Detailed guide for renew, upload, list, revoke |
| [Architecture](docs/architecture.md) | How it works under the hood |
| [Troubleshooting](docs/troubleshooting.md) | Common issues and fixes |

## Development

```bash
bundle install
bundle exec minitest test/   # tests (no network, certbot or op needed)
bundle exec rubocop
```
