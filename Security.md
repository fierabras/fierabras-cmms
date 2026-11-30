# Security Policy

This policy covers Fierabras CMMS: the server (`api/`), the web application (`frontend/`) and the Docker Compose
deployment of this repository.

## Reporting a vulnerability

**Do not report security vulnerabilities in public issues, pull requests or discussions.**

Report them privately with a
[security advisory of this repository](https://github.com/fierabras/fierabras-cmms/security/advisories/new). It is the
only channel.

## What to include

As much as possible of the following:

- Type of vulnerability (for example SQL injection, authentication bypass, XSS, privilege escalation)
- Affected component (API, web application, Docker deployment)
- File paths or code locations involved
- Affected revision: the commit or tag, shown by `GET /api/source` when it is configured
- Steps to reproduce it and, if possible, a proof of concept
- Potential impact

Do not include real data or credentials of an installation.

## Versions covered

Fixes are made on the branch `fierabras-main`. There are no maintained branches of earlier versions.

The mobile application (`mobile/`) and the public site (`home/`) are inherited and outside the scope of the fork.

## Disclosure

Please keep the report private until a fix is published. There is no committed response time. The advisory can credit
the reporter, if they wish.

## Recommendations for an installation

- Replace every sample credential of `.env.example`, `JWT_SECRET_KEY` included.
- Set `ALLOWED_ORGANIZATION_ADMINS`: when it is empty, anybody who reaches the server can create an organization.
- Keep the super administrator disabled when it is not needed
  ([guide](./dev-docs/SuperAdmin%20password%20update%20guide.md)).
- Use HTTPS ([Set up TLS](./dev-docs/Set%20up%20TLS.md)).
- Publish only the port of NGINX; the other services need no port on the host.
- Make backups and keep them outside the server ([Backup](./dev-docs/Backup.md)).
- Keep the source, and the images built from it, up to date.
