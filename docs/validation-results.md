# Validation results

## December 9, 2026 — final deployment

| Check | Observed result |
|---|---|
| Existing Compose startup | Both containers running; PostgreSQL healthy |
| Realm discovery | HTTP 200 on port 8084 |
| Source database | master and it610-project; alice, bob, project-admin |
| PostgreSQL dump | Exit 0; 251 KiB as displayed by ls -lh |
| Archive inspection | Custom format, gzip, 536 entries; PostgreSQL 17.11 |
| Isolated restore | Exit 0 with --exit-on-error |
| Restored realms and users | Same two realms and three usernames |
| Restored credential types | Alice password; Bob password and OTP; project-admin password and OTP |
| Cleanup | Recovery container removed; original services still running and PostgreSQL healthy |
| Backup exclusion | git check-ignore confirmed backup path ignored |

October testing documented in the README included interactive password and MFA login, container recreation with persistence, and original single-container backup and restoration. December testing did not repeat interactive logins or start Keycloak against the recovered database. Credential-record presence is not proof of successful authentication. No production readiness, external application authorization or availability guarantee is claimed.

AI assistance: ChatGPT assisted with command guidance, troubleshooting and documentation in October and December 2026. The student executed the local commands and supplied observed results.
