# Containerized Identity and Access Management with Keycloak

**Muhammed Baran Boybey — IT610 Systems Administration — Fall 2026**

## Project purpose and scope

I built a containerized Identity and Access Management (IAM) server for a small organization or controlled technology lab. Keycloak provides centralized management of accounts, groups, roles, password policies, and multifactor authentication (MFA). The project also demonstrates server administration through Docker image creation, persistent storage, log inspection, backup, and recovery.

The midterm implementation runs Keycloak in one container with its embedded development database. I implemented the final deployment using Docker Compose with Keycloak and PostgreSQL in separate containers. These are independent deployments: the Compose version was initialized from a public configuration template, and its demonstration accounts were created separately. It does not automatically use the original deployment's accounts or database.

## Architecture and configuration

| Component | Single-container midterm | Compose final deployment |
|---|---|---|
| Keycloak | Custom image based on `quay.io/keycloak/keycloak:26.8.0` | Built from the same Dockerfile |
| Database | Embedded H2 development database | `postgres:17` in a separate service |
| Browser access | `http://localhost:8081` | `http://localhost:8084` |
| Persistent storage | `it610-keycloak-data` at `/opt/keycloak/data` | `postgres-data` at `/var/lib/postgresql/data` |
| Initialization | Configured through the admin console | Safe realm JSON imported on first startup |

The Dockerfile adds project metadata and uses `CMD ["start-dev"]`. It inherits Keycloak's entrypoint from the official image. This is a small customization of the official distribution, rather than an application written from scratch. `docker build` creates the image; containers are running instances of that image. Application data is stored separately from the image.

In Compose, the database hostname is the service name `postgres`, resolved on the Compose network. PostgreSQL has no published host port. Keycloak publishes its HTTP port only on `127.0.0.1`, limiting browser access to the local computer. A PostgreSQL health check uses `pg_isready`, and Keycloak depends on the database becoming healthy. This checks database readiness; it does not constitute a Keycloak application health check.

## Identity configuration

I separated administration and demonstration users into two realms. A realm is an independent identity-management boundary with its own users and configuration. The `master` realm contains `project-admin`; `it610-project` contains Alice and Bob. Selecting a realm in the admin console changes which realm is being managed, but does not move accounts between realms.

| Account | Realm | Group | Assigned access | Login behavior |
|---|---|---|---|---|
| `alice` | `it610-project` | Employees | `employee` through group membership | Password |
| `bob` | `it610-project` | Managers | `employee` and `manager` through group membership | Password and authenticator code |
| `project-admin` | `master` | Not required | Realm role `admin` | Password and authenticator code |

Employees maps to the `employee` role. Managers maps to both `employee` and `manager`. Assigning roles to groups allows users to inherit access through membership, reducing repeated per-user assignments. I inspected inherited role mappings in the console. Role configuration establishes identities and role assignments; a separate client application would be needed to demonstrate enforcement of these roles on application resources.

The project realm password policy requires a minimum of 12 characters, at least one uppercase letter, lowercase letter, digit, and special character, and a password that is not the username. This policy belongs to the project realm; it is not automatically applied to `master`. Sample passwords were set with the Temporary option disabled so normal login did not require an immediate password change.

I enabled the Configure OTP required action for Bob and the permanent administrator, then enrolled their authenticators. Alice intentionally demonstrates password-only authentication. This is a comparison between two configured login behaviors, rather than a realm-wide requirement that every user use MFA.

## Microsoft Authenticator integration

I used the third-party Microsoft Authenticator application to enroll and generate time-based one-time passwords (TOTP). Keycloak provides a QR code during enrollment; the app stores the shared secret and generates short-lived codes. Keycloak validates the code together with the user's password.

This uses Microsoft Authenticator as a TOTP application. It does not use Microsoft Entra ID, Microsoft single sign-on, or a Microsoft identity-provider connection. Each deployment has separate enrolled credentials, so I used distinct authenticator labels for the original and Compose accounts. QR codes, enrollment secrets, and recovery data must remain private.

## Persistent storage and bind mounts

The original named volume stores Keycloak's data outside the container's writable layer. It contains the embedded database and supporting data. This allowed the server to retain accounts and configuration through a computer restart.

The Compose deployment stores its database in a PostgreSQL named volume. I ran `docker compose down` followed by `docker compose up -d`, which removed and recreated the containers and network. Bob's password and MFA login continued to work afterward. This demonstrates that persistent data remained in the volume even when the containers were replaced. `docker compose down -v` would remove Compose-managed volumes and must not be used for an ordinary shutdown.

Compose also mounts `./config` at `/opt/keycloak/data/import:ro`. This is a read-only bind mount from the project directory, used to supply the public realm template. It is configuration input, not a database backup. Startup import skips a realm that already exists, so editing this file does not automatically update an existing deployment.

## Public files and private configuration

| File | Purpose |
|---|---|
| `Dockerfile` | Defines the customized Keycloak image |
| `compose.yaml` | Defines Keycloak, PostgreSQL, networking, health dependency, and storage |
| `config/it610-project-realm.json` | Public realm, role, group, and password-policy template |
| `.env.example` | Names the required environment variables without real passwords |
| `.gitignore` | Excludes private configuration and backups from Git |
| `.dockerignore` | Excludes private files from the Docker build context |
| `README.md` | Setup, administration, validation, and recovery documentation |

The public realm template deliberately excludes users, password hashes, and OTP secrets. A new installation requires creation of Alice, Bob, and the permanent administrator, along with password assignment and MFA enrollment. The local `.env` supplies `DB_PASSWORD` and `ADMIN_PASSWORD` to Compose. It remains private. Environment variables are convenient for this local lab but are not a complete production secret-management solution.

## Build and run

Prerequisites: Docker Desktop using Linux containers, Docker Compose, and Git Bash on Windows (or a compatible Bash shell). Start Docker Desktop before running commands from the project directory.

### Compose final deployment

For a **new installation**, copy the example and replace both placeholders with different, strong passwords:

```bash
cp .env.example .env
```

Do not overwrite an existing configured `.env`. Then run:

```bash
docker compose config --quiet
docker compose up -d --build
docker compose ps
docker compose logs --tail=100 keycloak
```

Open the admin console at `http://localhost:8084/admin/` using the bootstrap `admin` account. Create `project-admin` in `master`, assign its realm role `admin`, set its password, and enroll MFA. Verify the permanent account works before deleting the temporary bootstrap account.

Select `it610-project`, create Alice and Bob, set permanent passwords meeting the policy, and join the corresponding groups. Set Configure OTP for Bob and complete enrollment through the account page at `http://localhost:8084/realms/it610-project/account/`. Verify Alice's password login and Bob's password-plus-code login.

Normal lifecycle commands:

```bash
docker compose stop
docker compose start
docker compose down
docker compose up -d
```

Use `stop`/`start` to retain the existing containers. Use `down`/`up` to remove and recreate them while preserving the named volume. The template import is for initialization, not ongoing reconciliation of console changes.

### Original midterm deployment

Build the original image:

```bash
docker build -t it610-keycloak:midterm .
```

For the existing lab container:

```bash
docker start it610-keycloak
docker stop it610-keycloak
docker logs --tail=100 it610-keycloak
```

For a new single-container installation, first set a private bootstrap password in the shell:

```bash
read -rsp 'Bootstrap password: ' KC_BOOTSTRAP_ADMIN_PASSWORD
printf '\n'
export KC_BOOTSTRAP_ADMIN_PASSWORD
MSYS_NO_PATHCONV=1 docker run -d --name it610-keycloak \
  -p 127.0.0.1:8081:8080 \
  -e KC_BOOTSTRAP_ADMIN_USERNAME=admin \
  -e KC_BOOTSTRAP_ADMIN_PASSWORD \
  -v it610-keycloak-data:/opt/keycloak/data \
  it610-keycloak:midterm
unset KC_BOOTSTRAP_ADMIN_PASSWORD
```

Configure the realm and identities described above, or import the safe template through the console's realm-creation workflow. These creation commands are for a fresh installation; they are not needed when the named container already exists. `MSYS_NO_PATHCONV=1` prevents Git Bash from rewriting Linux container paths into Windows paths.

## Linux administration and log inspection

I inspected the container's operating system, execution identity, working directory, file permissions, and storage paths. The original image reported RHEL 9.8, the `keycloak` user with UID 1000, and group ID 0. Membership in group 0 does not make the process the root user: its user ID remains 1000. I also inspected ownership and permissions on `/opt/keycloak/data` and the volume's read/write mount.

Useful inspection commands:

```bash
MSYS_NO_PATHCONV=1 docker exec it610-keycloak sh -c 'whoami; id; pwd; cat /etc/os-release; ls -ld /opt/keycloak/data; ls /opt/keycloak/data'
docker inspect it610-keycloak --format '{{json .Mounts}}'
docker volume inspect it610-keycloak-data
docker compose logs --tail=100 postgres
docker compose logs --tail=100 keycloak
docker stats --no-stream
```

Docker logs show the application's standard output and error streams, including startup, database connection, and authentication messages. Database transaction-log files serve database recovery purposes; they are different from application logs. During testing, I identified failed-login messages caused by incorrect credentials and confirmed successful startup and subsequent login. Development-mode warnings describe the selected runtime mode and should not be confused with a fatal startup failure.

## Backup and recovery: original deployment

I completed two separate recovery tests. The realm export restored the project realm and Bob's login into an isolated deployment on port 8082. The full-volume backup restored the original data into another named volume, served on port 8083, where I verified administrator access. These tests used separate target volumes so the working source deployment remained available.

### Realm export

Stop the source before exporting its embedded database. Use a uniquely named helper so an earlier helper does not cause a name conflict:

```bash
mkdir -p backups
docker stop it610-keycloak
MSYS_NO_PATHCONV=1 docker run --name it610-realm-export-docs \
  -v it610-keycloak-data:/opt/keycloak/data \
  it610-keycloak:midterm export --db dev-file \
  --realm it610-project --dir /tmp/export --users realm_file
MSYS_NO_PATHCONV=1 docker cp \
  it610-realm-export-docs:/tmp/export/it610-project-realm.json \
  ./backups/it610-project-realm.json
docker start it610-keycloak
```

Check that the export and copy succeed. If either fails, restart the original server and troubleshoot before treating the file as a usable backup. For a future repeat, remove only the completed export helper or choose a new helper name.

A CLI realm export includes users but is not a complete database backup. It omits some operational state, such as sessions and events. The project realm export also excludes the separate `master` realm. The Admin Console's partial export is not a substitute for this user-inclusive CLI export.

### Full-volume backup

The Keycloak image does not include `tar`, so I used an Alpine helper container. The source volume is mounted read-only. Stopping the original server prevents database writes while copying its files.

```bash
docker stop it610-keycloak
MSYS_NO_PATHCONV=1 docker run --name it610-volume-backup-docs \
  -v it610-keycloak-data:/source:ro alpine:3.22 \
  sh -c 'tar -czpf /tmp/keycloak-volume.tar.gz -C /source .'
MSYS_NO_PATHCONV=1 docker cp \
  it610-volume-backup-docs:/tmp/keycloak-volume.tar.gz \
  ./backups/keycloak-volume.tar.gz
docker start it610-keycloak
```

This archives the data volume, including the embedded database containing both realms. It does not archive the Docker image, container definition, or files outside that volume; retain the project configuration as well. Check each command succeeds, and restart the source if a backup step fails. Repeated runs require a fresh helper name or removal of the completed helper.

### Restore into a new volume

The following example uses a new recovery volume and container names. Do not use a volume containing data that must be preserved.

```bash
MSYS_NO_PATHCONV=1 docker create --name it610-volume-recovery-docs \
  -v it610-keycloak-recovery-docs:/restore alpine:3.22 \
  sh -c 'tar -xzpf /tmp/keycloak-volume.tar.gz -C /restore'
MSYS_NO_PATHCONV=1 docker cp ./backups/keycloak-volume.tar.gz \
  it610-volume-recovery-docs:/tmp/keycloak-volume.tar.gz
docker start -a it610-volume-recovery-docs
MSYS_NO_PATHCONV=1 docker run -d --name it610-keycloak-recovery-docs \
  -p 127.0.0.1:8083:8080 \
  -v it610-keycloak-recovery-docs:/opt/keycloak/data \
  it610-keycloak:midterm
```

The previously tested recovery container on port 8083 must be stopped before this example can use that port. Check extraction and startup logs, then verify the restored accounts and MFA. Stop the recovery server when finished. Restore with the same tested Keycloak version before attempting an upgrade.

Backups contain sensitive account data, password hashes, and authenticator secrets. They are excluded from the public repository. These locally stored lab backups are not an off-device disaster-recovery strategy.

## Validation completed

| Check | Result |
|---|---|
| Custom image and original container startup | Successful |
| Project users, groups, and inherited role assignments | Verified in the admin console |
| Bob password and MFA login | Successful in both deployments |
| Alice password-only login | Successful in both deployments |
| Permanent administrator MFA | Successful in both deployments |
| Original deployment after a computer restart | Accounts and login remained available |
| CLI realm export and isolated restore | Successful; Bob login verified |
| Original full-volume backup and isolated restore | Successful; administrator access verified |
| Compose PostgreSQL readiness and Keycloak connection | Successful |
| Compose container removal and recreation | Successful; Bob login and MFA preserved |
| PostgreSQL backup and restore | Successful; isolated database restoration verified on December 9, 2026 |

## Troubleshooting and maintenance

- If Docker commands cannot connect, start Docker Desktop and confirm the engine is available.
- If Keycloak has just started, allow it to finish initialization and inspect its logs before retrying the browser.
- If groups or users appear missing, check the selected realm. Alice and Bob belong to `it610-project`; the administrator belongs to `master`.
- If Bob cannot log into the admin console, use the project account URL instead. His manager role does not grant Keycloak administrative access.
- If an OTP code fails, use the authenticator entry for the correct deployment and check the device's time synchronization.
- If a container exits, inspect its status and logs. An engine interruption, application error, and out-of-memory event require different remedies; an exit alone does not establish the cause.
- If a password is changed, older backups retain the older state. Take a new backup when current credentials or enrollment changes must be recoverable.
- Avoid printing `.env`, full environment inspection, or expanded Compose configuration when sharing output. `docker compose config --quiet` validates without displaying resolved passwords.

Updates should be planned and tested. Before changing the Keycloak image tag, take a current backup, review version-specific upgrade guidance, and test against a separate recovery deployment. Rebuild and recreate the intended deployment only after successful validation. PostgreSQL major-version upgrades require a database migration plan; changing its image tag alone is not a safe upgrade procedure. The `postgres:17` tag fixes the major version but can receive newer minor releases.

## Limitations

Both deployments use `start-dev` and local HTTP for coursework. A production deployment would need production-mode configuration, HTTPS, appropriate hostnames, stronger secret management, monitoring, and a tested operational recovery plan. Docker containers share the host kernel; they are not full virtual machines.

The Compose final deployment demonstrates database separation and persistence. PostgreSQL backup and isolated database restoration were successfully tested on December 9, 2026. Both realms, all three user accounts, and the expected password and OTP credential records were recovered. Interactive authentication against the restored database was not retested. No separate protected client application, external Microsoft identity federation, automated MFA policy for every administrator, or production availability claim is included in this project.

## References and AI assistance

- [IT610 project guidance](https://rxt1077.github.io/it610/slides/project.html)
- [Keycloak container documentation](https://www.keycloak.org/server/containers)
- [Keycloak realm import and export](https://www.keycloak.org/server/importExport)
- [Keycloak database configuration](https://www.keycloak.org/server/db)
- [Docker Compose startup order](https://docs.docker.com/compose/how-tos/startup-order/)
- [Docker volumes](https://docs.docker.com/engine/storage/volumes/)

I used OpenAI ChatGPT/Codex to assist with configuration guidance, troubleshooting, explanations, and preparation of this documentation during October and December 2026. I performed the configuration and validation on my local computer. The validation table distinguishes completed tests from work that remains untested. AI assistance is disclosed in accordance with the course requirement; official documentation is linked above as technical reference material.

## Final project documentation

The final Docker Compose deployment is supported by the following guides:

- [Getting-started guide](docs/getting-started.md)
- [Administrator guide](docs/administrator-guide.md)
- [Maintenance checklist](docs/maintenance-checklist.md)
- [Backup and recovery guide](docs/backup-and-recovery.md)
- [Validation results](docs/validation-results.md)

## Final validation - December 9, 2026

The existing Docker Compose deployment was restarted successfully.
PostgreSQL reported healthy status, and the Keycloak OpenID
configuration endpoint returned HTTP 200.

A PostgreSQL custom-format backup was created using pg_dump.
The backup was approximately 251 KiB and contained 536 archive
entries. Both backup and restoration completed with exit code 0.

Restoration was performed in a separate, network-isolated
PostgreSQL 17 container. SQL queries confirmed recovery of both
realms, all three user accounts, and five credential records.

The temporary recovery container and its anonymous volume were
removed after verification. The original deployment remained
operational, and the sensitive backup was excluded from Git.

Interactive login and MFA were previously tested in October.
December validation confirmed service availability and database
recovery, but did not repeat interactive authentication tests.
