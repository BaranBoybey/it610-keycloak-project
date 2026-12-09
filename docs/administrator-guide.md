# Administrator guide

Open http://localhost:8084/admin/. For a fresh deployment, sign in using the bootstrap admin, select `master`, create `project-admin`, assign the realm role `admin`, set a permanent strong password and add the Configure OTP required action. Enroll using an authenticator app and verify the new administrator can sign in before deleting the bootstrap account.

## Project identities

Select the `it610-project` realm. Check that Employees maps to `employee` and Managers maps to `employee` and `manager`. Create the following users on a fresh installation; do not recreate existing users.

| User | Group | Authentication |
|---|---|---|
| alice | Employees | Password |
| bob | Managers | Password and OTP |

Under Users, create each account, set a permanent password in Credentials and assign the appropriate group. Inspect inherited role mappings. Under Authentication, verify the project password policy: at least 12 characters, uppercase, lowercase, digit, special character and not the username. This policy does not automatically apply to master.

For Bob, add Configure OTP as a required action and sign in at http://localhost:8084/realms/it610-project/account/. Scan the enrollment QR code using Microsoft Authenticator and complete enrollment. Verify Alice can sign in with a password and Bob requires a code. Microsoft Authenticator is used as a TOTP generator, not as Entra ID federation. Never publish QR codes, OTP secrets or passwords.

## Routine administration

Create users only when authorized, assign the minimum required groups, review inherited roles, disable departing users, and review active sessions. For a password or OTP reset, verify the user's identity first, reset only the required credential, and require re-enrollment where appropriate. Review administrator access separately in master. Back up after significant changes. Role mappings alone do not demonstrate authorization enforcement in an external client application.
