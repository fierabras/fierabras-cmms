<p align="center"><img src="frontend/public/static/images/logo/logo.png" width="80" alt="Fierabras CMMS"></p>
<h1 align="center">Fierabras CMMS</h1>

Fierabras CMMS is a self-hosted, web-based maintenance management system (CMMS): work orders, requests, preventive
maintenance, assets, locations, meters, inventory and purchasing. It is an **unofficial fork of
[Atlas CMMS](https://github.com/Grashjs/cmms)**, derived from its commit `44069b69`, and it is distributed under the
[GNU Affero General Public License v3.0](./LICENSE) (AGPL-3.0-only). It is not affiliated with or endorsed by INTELLOOP
LLC or Grashjs; see [License, attribution and source offer](#license-attribution-and-source-offer).

## Contents

1. [Fierabras CMMS](#fierabras-cmms)
2. [Why this fork exists and project direction](#why-this-fork-exists-and-project-direction)
3. [What is different from Atlas CMMS](#what-is-different-from-atlas-cmms)
4. [Status and known limitations](#status-and-known-limitations)
5. [Install and run](#install-and-run)
6. [Documentation](#documentation)
7. [License, attribution and source offer](#license-attribution-and-source-offer)

## Why this fork exists and project direction

The fork offers a complete CMMS under the AGPLv3 only, without commercial restrictions. Its direction:

- **AGPLv3 only.** Every function is available; no license key, plan or payment is required.
- **Self-hosted.** Each organization runs its own installation, with images built from this source.
- **Data that lasts.** A record that others depend on is kept, and what is deleted, archived or reopened leaves a
  trace. This has priority over new functions.
- **Independence.** Since 2026-11-16 the fork is not synchronized with Atlas CMMS. Applicable fixes are ported or
  reimplemented one by one.
- **Web and server.** The fork maintains `frontend/` and `api/`. The inherited mobile application (`mobile/`) and
  public site (`home/`) are outside its scope and are not tested.

Fierabras CMMS is maintained by the [`fierabras`](https://github.com/fierabras/fierabras-cmms) organization on GitHub.
The only channel for questions and bug reports is the
[issue tracker of this repository](https://github.com/fierabras/fierabras-cmms/issues).

## What is different from Atlas CMMS

A summary; the complete list, with references, is in
[Differences from Atlas CMMS](./dev-docs/Differences%20from%20Atlas%20CMMS.md).

| Group | In Fierabras CMMS |
|---|---|
| License and distribution | AGPL-3.0-only, no license key, every feature enabled, images built locally |
| Product scope | Web and server. No administration of public request portals in the web application |
| Persistence and deletion | A record in use is not deleted (HTTP 409 with the reason). Work orders are archived, closed requests do not change, every stock change leaves a movement, and an audit log records deletions |
| Security and access | Role and permission rules enforced on the server, invitation required to sign up with a role, super administrator disabled by default, permission changes effective on the next request |
| Reliability | Unique folios, one timer per technician and work order, external services that fail without undoing the operation, one work order per preventive occurrence |
| Web interface | Own name and logos, configurable request fields, links between a request and its work order, notices of expired session and of errors |
| Export and import | XLSX export of work orders and requests with the filters of the list; export and import over plain HTTP |
| Operation | Automatic restart, health checks, revised backup and restore, optional HTTPS, own continuous integration |

## Status and known limitations

The fork is in active development on the branch `fierabras-main`. LDAP, Google Cloud storage and the subscription plan
mechanism are inherited and have not been verified.

Known limitations ([details](./dev-docs/Differences%20from%20Atlas%20CMMS.md#9-known-limitations)):

- Importing rows with the ID of existing records overwrites those records: fields that the file leaves empty are
  cleared. A file exported in Spanish is not read back.
- Importing preventive maintenances may set the start date one day earlier and does not read "required signature".
- Everybody must use one address, the one in `PUBLIC_SERVER_URL`: from any other, live notifications, exports and
  imports do not work.
- Changing a password does not invalidate the tokens already issued.
- The work order of a scheduled preventive maintenance that falls due while the server is stopped is not generated
  afterwards.
- An expired token gets HTTP 403 with an empty body.
- The texts added by the fork exist in English and Spanish; the other inherited languages show them in English.
- Some names and default texts are still those of the original project (see
  [Inherited names](./dev-docs/Differences%20from%20Atlas%20CMMS.md#10-inherited-names)).

## Install and run

Requirements: Git, Docker and Docker Compose. The first start builds the images from the source.

1. Get the source and create the configuration file:
   ```bash
   git clone https://github.com/fierabras/fierabras-cmms.git
   cd fierabras-cmms
   cp .env.example .env
   ```
2. Edit `.env`. Replace at least `POSTGRES_USER`, `POSTGRES_PWD`, `MINIO_USER`, `MINIO_PASSWORD` and
   `JWT_SECRET_KEY`: the values of the example are public. Set `PUBLIC_SERVER_URL` if users do not enter through
   `localhost`.
3. Build and start:
   ```bash
   docker compose up -d --build
   ```
4. Open `http://localhost:3000`.

The database schema is created and updated when the API starts. To update an installation, make a
[backup](./dev-docs/Backup.md), get the new source (`git pull`) and repeat step 3. For HTTPS, see
[Set up TLS](./dev-docs/Set%20up%20TLS.md).

For a production server, use the standard procedure of [Deploy and update](./dev-docs/Deploy%20and%20update.md): fixed
folders, a backup before each update and a script that runs and verifies every step.

> **Inherited names.** The commands and the Docker resources keep technical names of the original project: the
> Compose project `atlas-cmms`, the containers `atlas_db`, `atlas-cmms-backend`, `atlas-cmms-frontend`, `atlas_minio`
> and `atlas_nginx`, the volumes `atlas-cmms_postgres_data` and `atlas-cmms_minio_data`, and the script
> [`atlas-backup.sh`](./scripts/backup/atlas-backup.sh).

### Environment variables

They are set in `.env`; [`.env.example`](.env.example) lists them.

| Name | Required | Description | Value in `.env.example` |
|---|---|---|---|
| POSTGRES_USER | Yes | PostgreSQL user | Sample; replace it |
| POSTGRES_PWD | Yes | PostgreSQL password | Sample; replace it |
| MINIO_USER | Yes | MinIO user | Sample; replace it |
| MINIO_PASSWORD | Yes | MinIO password | Sample; replace it |
| JWT_SECRET_KEY | Yes | JWT secret key. Generate with `openssl rand -base64 32` | Sample; replace it |
| PUBLIC_SERVER_URL | Yes | Official address, for example `http://your.public.ip:3000`, without a final slash | `http://localhost:3000` |
| SOURCE_CODE_URL | See [source offer](#corresponding-source-offer-agplv3-13) | Public repository of the source of this installation. Empty, the source link is not shown | `https://github.com/fierabras/fierabras-cmms` |
| SOURCE_REVISION | See [source offer](#corresponding-source-offer-agplv3-13) | Exact commit or tag deployed | (empty) |
| ALLOWED_ORGANIZATION_ADMINS | Recommended | Comma-separated emails allowed to create organizations without an invitation. **Empty, anybody can create an organization** | (empty) |
| SUPER_ADMIN_ENABLED, SUPER_ADMIN_EMAIL, SUPER_ADMIN_PASSWORD | No | Platform super administrator, disabled by default ([guide](./dev-docs/SuperAdmin%20password%20update%20guide.md)) | `false`, (empty), (empty) |
| ENABLE_EMAIL_NOTIFICATIONS | No | Enables email notifications. Requires a mail service | `false` |
| INVITATION_VIA_EMAIL | No | Sends the user invitations by email. Requires `ENABLE_EMAIL_NOTIFICATIONS` | `false` |
| MAIL_TYPE | No | Mail service: `SMTP` or `SENDGRID` | `smtp` |
| SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PWD | No | SMTP server and account | `smtp.gmail.com`, `587`, (empty), (empty) |
| SMTP_FROM | No | SMTP from address, if different from the user | (empty) |
| SENDGRID_API_KEY, SENDGRID_FROM_EMAIL | No | SendGrid key and sender | (empty) |
| MAIL_RECIPIENTS | No | Comma-separated emails that receive notices such as new signups | (empty) |
| STORAGE_TYPE | No | File storage: `MINIO` or `GCP` (Google Cloud Storage, inherited, not verified) | `MINIO` |
| GCP_JSON, GCP_PROJECT_ID, GCP_BUCKET_NAME | No | Google Cloud Storage settings ([instructions](./GCP-setup.md)) | (empty) |
| GOOGLE_KEY | No | Google Maps API key | (empty) |
| GOOGLE_TRACKING_ID | No | Google Analytics tracking ID | (empty) |
| ENABLE_SSO | No | Enables OAuth2 sign-in. Set `PUBLIC_SERVER_URL` as authorized origin and `${PUBLIC_SERVER_URL}/api/oauth2/callback/${OAUTH2_PROVIDER}` as authorized redirect URI in the provider | `false` |
| OAUTH2_PROVIDER, OAUTH2_CLIENT_ID, OAUTH2_CLIENT_SECRET | If SSO | Provider (`google` or `microsoft`) and its client | (empty) |
| LDAP_ENABLED | No | Enables LDAP (inherited, not verified). It needs [more variables](./dev-docs/LDAP_SETUP.md) | `false` |
| LOGO_PATHS | No | Own logos, for example `{"dark": "dark.png", "white": "white.png"}`, in a folder named `logo` next to `docker-compose.yml` | (empty) |
| CUSTOM_COLORS | No | Own colors, hexadecimal, for example `{"emailColors":"#00A0E3","primary":"#EE4B2B","secondary":"#6E759F","success":"#57CA22","warning":"#FFA319","error":"#FF1943","info":"#33C2FF","black":"#223354","white":"#ffffff","primaryAlt":"#000C57"}` | (empty) |
| BRAND_CONFIG | No | Own brand, for example `{"name": "Example", "shortName": "EX", "website": "https://example.com", "mail": "contact@example.com"}` | (empty) |
| DEMO_LINK | No | Inherited link to a demo | (empty) |
| LICENSE_KEY | No | Inherited; not used by the fork | (empty) |
| SPRING_PROFILES_ACTIVE | No | Spring profile of the API | Commented; `prod` by default |
| SMTP_CONNECTION_TIMEOUT_MS, SMTP_TIMEOUT_MS, SMTP_WRITE_TIMEOUT_MS | No | Time limits of the mail server, in milliseconds | Commented; `15000`, `30000`, `30000` by default |
| EXTERNAL_HTTP_CONNECT_TIMEOUT_MS, EXTERNAL_HTTP_READ_TIMEOUT_MS | No | Time limits of webhooks, SendGrid and push notifications, in milliseconds | Commented; `10000`, `20000` by default |
| COMPOSE_FILE | No | Set it as in [Set up TLS](./dev-docs/Set%20up%20TLS.md) to keep HTTPS on | Commented |

### Build from source

- `docker compose build --no-cache` builds the **local** images `fierabras/cmms-api:local` and
  `fierabras/cmms-frontend:local` from the modified source (see [`docker-compose.yml`](./docker-compose.yml)). The
  original `intelloop/atlas-cmms-backend` and `intelloop/atlas-cmms-frontend` images are **not** used.
- [`api/`](api): Java 17, Spring Boot 3, Maven, Liquibase, PostgreSQL. [`frontend/`](frontend): React and TypeScript.

## Documentation

The guides for [LDAP](./dev-docs/LDAP_SETUP.md) and [Google Cloud Storage](./GCP-setup.md) are inherited and have not been verified in the
fork. The commands of the guides keep inherited technical names: see
[Inherited names](./dev-docs/Differences%20from%20Atlas%20CMMS.md#10-inherited-names).

| Document | Content |
|---|---|
| [Differences from Atlas CMMS](./dev-docs/Differences%20from%20Atlas%20CMMS.md) | What this fork does differently, and known limitations |
| [Deploy and update](./dev-docs/Deploy%20and%20update.md) | Standard installation and update on a Debian or Ubuntu server |
| [Backup](./dev-docs/Backup.md) | Backup and restore |
| [Set up TLS](./dev-docs/Set%20up%20TLS.md) | HTTPS |
| [Change the Port](./dev-docs/Change%20the%20Port.md) | Port of the web application |
| [SuperAdmin password update guide](./dev-docs/SuperAdmin%20password%20update%20guide.md) | Platform super administrator |
| [Run SQL command](./dev-docs/Run%20SQL%20command.md) | Run SQL on the database of the stack |
| [Fix Liquibase lock](./dev-docs/Fix%20Liquibase%20lock.md) | Release a blocked migration lock |
| [Factory Reset](./dev-docs/Factory%20Reset.md) | Delete all the data and start again |
| [LDAP setup](./dev-docs/LDAP_SETUP.md) | LDAP (inherited, not verified in the fork) |
| [Deletion conflicts and audit log](./dev-docs/Deletion%20conflicts%20and%20audit%20log.md) | For developers: rejected deletions and the audit log |
| [Run tests](./dev-docs/Run%20tests.md) | For developers: backend tests |
| [Add translation](./dev-docs/Add%20translation.md) | For developers: add a language |
| [Spanish user guide](./dev-docs/Spanish%20user%20guide.pdf) | User guide in Spanish. Inherited: it describes the original project; for what no longer applies, see [Differences from Atlas CMMS](./dev-docs/Differences%20from%20Atlas%20CMMS.md) |

## License, attribution and source offer

Fierabras CMMS is distributed exclusively under the
[GNU Affero General Public License v3.0](./LICENSE) (AGPL-3.0-only).

This repository is a community fork of [Atlas CMMS](https://github.com/Grashjs/cmms),
modified and distributed **exclusively** under that license.

**Dates of modification:** 2026-08, 2026-09 and 2026-11. **Status:** unofficial community fork, not
affiliated with or endorsed by INTELLOOP LLC or Grashjs. See [`NOTICE.md`](./NOTICE.md).

### Licensing of the fork

- All commercial license restrictions are removed by a local AGPL policy; the
  self-hosted fork does not require an external license or purchase.
- All `LicenseEntitlement` values and all `PlanFeatures` are enabled; there are
  no per-resource usage caps for self-hosted deployments.
- Original copyright, trademark, and attribution notices are retained; this
  fork adopts **only** AGPL-3.0-only.
- Trademarks (name "Atlas CMMS", logos) belong to INTELLOOP LLC and are **not**
  licensed under AGPLv3; the fork uses them only as historical attribution until
  a distinguishable identity replaces them.

### Corresponding source offer (AGPLv3 §13)

Users interacting with this software remotely over a network may obtain the
exact Corresponding Source for the deployed revision:

- Configure `SOURCE_CODE_URL` (public repository URL of the fork) and
  `SOURCE_REVISION` (exact commit/tag deployed) — at runtime, no rebuild needed.
  Keep them accurate: whoever modifies and deploys the software offers the source
  of that modified version.
- A visible "Código fuente — AGPLv3" link is shown on the login screen, and a
  source code button inside the authenticated app layout.
- A public endpoint `GET /api/source` (`/source` on the backend) returns:
  `{ "license": "AGPL-3.0-only", "sourceCodeUrl": ..., "revision": ..., "correspondingSourceUrl": ... }`.

### Relationship with Atlas CMMS

- Fierabras CMMS is derived from [Atlas CMMS](https://github.com/Grashjs/cmms) up
  to commit `44069b69`.
- Since 2026-11-16 it evolves independently, without synchronization
  with upstream.
- Applicable security fixes are ported or reimplemented individually.
- Attribution and AGPLv3 obligations are retained; see
  [`NOTICE.md`](./NOTICE.md).
