# Getting started

The final lab deployment uses Keycloak and PostgreSQL 17 under Docker Compose. It is intended for local use, not production.

## Prerequisites and installation

Install Docker Desktop with Linux containers, Docker Compose and Git. In Git Bash:

```bash
git clone https://github.com/BaranBoybey/it610-keycloak-project.git
cd it610-keycloak-project
cp .env.example .env
```

For a new installation, edit `.env` and replace both placeholders with distinct strong passwords. Never overwrite an existing `.env` or commit it. Then run:

```bash
docker compose config --quiet
docker compose up -d --build
docker compose ps
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:8084/realms/it610-project/.well-known/openid-configuration
```

Wait for PostgreSQL to be healthy and Keycloak to return HTTP 200. Inspect `docker compose logs --tail=100 keycloak` if startup takes longer. Open http://localhost:8084/admin/ and sign in with the bootstrap administrator for a fresh installation. The realm template imports groups, roles and password policy, not users or secrets. Follow the [administrator guide](administrator-guide.md) to create accounts.

## Lifecycle

Use `docker compose stop` and `docker compose start` for routine shutdown and startup. `docker compose down` followed by `docker compose up -d` recreates containers while retaining the named database volume. Never use `down -v` for routine shutdown. PostgreSQL has no published host port; Keycloak is bound to localhost. See the [maintenance checklist](maintenance-checklist.md) and [recovery guide](backup-and-recovery.md).
