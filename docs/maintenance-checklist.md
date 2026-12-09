# Maintenance checklist

| Frequency | Task | Verification |
|---|---|---|
| Each startup | Check service status | `docker compose ps` shows both services running and PostgreSQL healthy |
| Each startup | Check Keycloak response | Realm discovery endpoint returns HTTP 200 |
| Weekly | Review logs | `docker compose logs --tail=100 keycloak` and `docker compose logs --tail=100 postgres` |
| Weekly | Review accounts and groups | Remove unnecessary access; review administrators and MFA |
| Weekly and after changes | Back up database | Check exit code, file size and archive readability |
| Periodically | Test recovery | Restore into isolated container; compare records |
| Before updates | Review release notes and back up | Test changes on separate deployment before updating working system |

Use `docker stats --no-stream` to inspect resource usage. A healthy PostgreSQL container does not guarantee Keycloak is ready; check its HTTP response separately. If startup fails, inspect logs, Docker Desktop status, database readiness and port conflicts. If login fails, verify realm, username, correct authenticator entry and device time. Do not print resolved Compose configuration or `.env` in shared logs.

## Updates

Review Keycloak and PostgreSQL release notes and compatibility. Preserve the current configuration and a verified backup. Test the intended image versions in a separate environment first. Change the Dockerfile image tag only after validation, then rebuild with `docker compose up -d --build` and repeat service and login checks. PostgreSQL major upgrades require a planned migration, not merely a tag change. If an upgrade changes database schema, rolling back an image alone may not work; restore a compatible pre-upgrade backup in a separate environment. Keep backup copies private and preferably encrypted off-device. This is a local development-mode lab, not a production availability design.
