# PostgreSQL backup and recovery

Run from the project directory in Git Bash. The source deployment can remain running during a logical `pg_dump`. Use a unique backup filename for each run; do not overwrite the only good backup.

```bash
mkdir -p backups
git check-ignore backups/keycloak-final.dump
docker compose exec -T postgres pg_dump -U keycloak -d keycloak -Fc > backups/keycloak-final.dump
echo "Backup exit code: $?"
ls -lh backups/keycloak-final.dump
docker compose exec -T postgres pg_restore --list < backups/keycloak-final.dump
```

Stop if the backup fails or the archive cannot be read. The dump contains sensitive identity data; keep it private and never commit it. A logical database backup does not include Docker configuration or environment secrets; retain those separately and securely.

## Isolated restoration (tested December 9, 2026)

Use a fresh container name and no published ports. Local trust authentication is only for this disposable network-isolated test.

```bash
docker run -d --name it610-postgres-recovery --network none \
  -e POSTGRES_USER=keycloak -e POSTGRES_DB=keycloak \
  -e POSTGRES_HOST_AUTH_METHOD=trust postgres:17
docker exec it610-postgres-recovery pg_isready -U keycloak -d keycloak
```

Wait until ready, then run:

```bash
docker exec -i it610-postgres-recovery pg_restore --exit-on-error -U keycloak -d keycloak < backups/keycloak-final.dump
echo "Restore exit code: $?"
```

Check exit code 0. Compare realms and usernames against the source using the same SQL queries via `docker compose exec -T postgres psql` and the recovery container:

```bash
docker exec it610-postgres-recovery psql -U keycloak -d keycloak -c "SELECT name FROM realm ORDER BY name;"
docker exec it610-postgres-recovery psql -U keycloak -d keycloak -c "SELECT username FROM user_entity ORDER BY username;"
docker exec it610-postgres-recovery psql -U keycloak -d keycloak -c "SELECT u.username, c.type FROM credential c JOIN user_entity u ON c.user_id = u.id ORDER BY u.username, c.type;"
```

After recording results, remove only the disposable container and its anonymous volume:

```bash
docker rm -f -v it610-postgres-recovery
docker compose ps
```

For actual service recovery, provision a fresh compatible PostgreSQL database with password authentication and private networking, restore before starting Keycloak, connect a compatible Keycloak instance to it, and verify realm configuration and interactive logins before switching service traffic. Never overwrite the working database merely to test recovery. This full application-level recovery was not tested in December; the isolated database restore was.
