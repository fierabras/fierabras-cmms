# Differences from Atlas CMMS

Fierabras CMMS is an unofficial fork of [Atlas CMMS](https://github.com/Grashjs/cmms). This document is for users and
developers who know the original project. It describes what Fierabras CMMS does differently.

- **Base of the comparison:** Atlas CMMS at commit `44069b69` (2026-08-04). Later changes of the original project are
  not considered.
- **State described:** `fierabras-main` at commit `a0b02331` (2026-11-29).
- **References:** "PR #n" is a pull request of the
  [Fierabras CMMS repository](https://github.com/fierabras/fierabras-cmms). The changes of August 2026 are in commit
  `888bf32a`.
- Origin, copyright, trademarks and license: see [`NOTICE.md`](../NOTICE.md) and [`LICENSE`](../LICENSE).

## Contents

1. [License and distribution](#1-license-and-distribution)
2. [Product scope](#2-product-scope)
3. [Persistence and deletion](#3-persistence-and-deletion)
4. [Security and access](#4-security-and-access)
5. [Reliability](#5-reliability)
6. [Web interface](#6-web-interface)
7. [Export and import](#7-export-and-import)
8. [Operation](#8-operation)
9. [Known limitations](#9-known-limitations)
10. [Inherited names](#10-inherited-names)

## 1. License and distribution

- **AGPL-3.0-only.** The fork is distributed only under the GNU AGPLv3. The commercial license text of the original
  project (`COMMERCIAL_LICENSE.MD`) is not part of this distribution (commit `b12af02f`, 2026-09-23).
- **No license key.** The license state is a local policy: every entitlement is granted, without a key, a license file
  or a call to an external license service (commit `888bf32a`).
- **No plan limits.** Every subscription plan has every feature. In a self-hosted installation (`CLOUD_VERSION` unset
  or `false`), subscriptions have no seat limit and no end date (commit `888bf32a`, PR #3).
- **Images built from this source.** Docker Compose builds `fierabras/cmms-api:local` and
  `fierabras/cmms-frontend:local`. The images published by the original project are not used (commit `888bf32a`).
- **Corresponding source offer.** The public endpoint `GET /api/source`, a link on the login screen and a button in
  the sidebar of the application lead to the source of the deployed revision (commit `888bf32a`).
- **Independent evolution.** Since 2026-11-16 the fork is not synchronized with the original project. Applicable fixes
  are ported or reimplemented one by one (PR #7).

## 2. Product scope

- The fork covers the **web application** (`frontend/`) and the **server** (`api/`).
- `mobile/` (mobile application) and `home/` (public site) come from the original project. The fork does not maintain
  or test them. `mobile/` is unchanged; in `home/`, the pricing pages were removed and the name and the logos were
  replaced in September 2026 (PR #4, #5).
- **Request portals.** The web application no longer has the screens that create and administer public request
  portals. The API and the public page of an existing portal remain (PR #42).
- LDAP, Google Cloud storage and the subscription plan mechanism are inherited and have not been verified in the fork.

## 3. Persistence and deletion

This is the largest change. The general rule: a record that other records depend on is not deleted.

### Deletions that are rejected

- The server answers **HTTP 409** with a stable code (for example `ASSET_IN_USE`) and, when applicable, the types of
  the records that block the deletion. The web application shows the reason (PR #22).
- The rule covers assets, locations, meters, parts, files, vendors, customers, users, teams, roles, checklists,
  preventive maintenances, request portals, custom fields, currencies, and the categories of work orders, costs,
  times, assets, meters, parts and purchase orders (PR #13, #22, #24, #27 to #30, #32, #34). Each rule defines which
  records block it; rows that only belong to the deleted record are deleted with it.
- Deleting demo data is rejected as a whole when a record that is not demo data uses it (PR #35).
- The mechanism is described in [Deletion conflicts and audit log](Deletion%20conflicts%20and%20audit%20log.md).

### Life cycle of the records

| Record | Behavior | PR |
|---|---|---|
| Work order | It is archived, never deleted: `DELETE` always answers 409. Archived, it only admits being restored. Completed, its labor, costs, tasks, parts, relations, files and assignees do not change until it is reopened; its own fields stay editable and new comments are admitted | #25, #26 |
| Request | Only a pending request is edited or deleted. An approved or rejected one is closed | #29 |
| Asset | It is archived and restored, and both operations are recorded. Archived, it is left out of lists and selectors by default and cannot be assigned to new records | #31 |
| Preventive maintenance | It is paused and resumed from its detail. One that generated work orders is not deleted. Its schedule is not deleted on its own | #34 |
| Purchase order | Approved or rejected, it is not deleted or answered again, and its lines do not change | #32 |
| Meter reading | It is never changed or deleted. A correction is a new reading | #30 |
| User | One cited by other records is not deleted; it can be disabled. "Delete my account" disables the user. A disabled user is not accepted in new references | #24 |

The exceptions to "never deleted" are the purge of demo data and the purge of a whole organization (below).

### Part ledger

Every change of the stock of a part (creation, consumption, its reversal, purchase order, adjustment, import, restock,
purge of demo data) leaves a movement with its origin, in the same transaction. Movements are not edited. A part
without stock control has no movements (PR #33).

### Audit log

Deletions, archiving and restoring, reopening of work orders, purges of demo data, preventive maintenances that did
not generate a work order and failed sends are recorded. The log is read-only (`GET /audit-logs`) and has a screen in
Settings, for roles that can view the settings (PR #22, #39, #41).

### Database

The fork adds 28 Liquibase changelog files with 217 change sets. Among other things, they replace the rules of foreign
keys, so that deleting a record cannot remove or unlink the records protected by the rules above, and add the indexes
that those keys need (PR #22 to #36). The migrations run when the server starts. Back up before the first start of the
fork on an existing database; two of them change data:

- Repeated folios of the same organization and type: the oldest record keeps its folio and the others take a new one
  (PR #23).
- Repeated timers of a technician on a work order: one stays and the others become stopped additional time entries,
  with their duration and rate (PR #40).

### Purge of an organization

An organization is purged outside the application, with
[`scripts/purge/purge-organization.sql`](../scripts/purge/purge-organization.sql), with a verified backup and the
server stopped (PR #36).

## 4. Security and access

- **Roles.** Default roles are not edited or deleted, and a role assigned to users is not deleted. Nobody grants
  permissions they do not hold, manages a user with a superior role or changes their own role. A role edit based on a
  version that someone else changed is rejected (PR #13).
- **Work order closing.** The closing requirements configured by the organization are checked on the server when a work
  order is completed, not only in the web application. New rows of an import are an exception (PR #13).
- **Signup with a role.** It always requires an invitation for that role and email. `ALLOWED_ORGANIZATION_ADMINS`
  keeps its original meaning: when set, only those emails create an organization without an invitation; **when empty,
  anybody can** (PR #14).
- **Platform super administrator.** It is configured with environment variables and is disabled by default; there are
  no default credentials. On an existing installation it is disabled at startup unless `SUPER_ADMIN_ENABLED=true`
  (PR #16). See [SuperAdmin password update guide](SuperAdmin%20password%20update%20guide.md).
- **Permission changes.** A change of role or of the permissions of a role applies on the next request (PR #38).
- **API keys.** The key of a disabled user stops working (PR #38).
- **Imports.** A file that updates existing records requires the permission to edit the records of others; for work
  orders, the right to edit each one (PR #13, #37).
- **Owner account.** The account of the owner of the organization is neither deleted nor disabled (PR #24).

## 5. Reliability

- **Folios.** The numbers of work orders, requests, assets, locations and preventive maintenances are taken with one
  atomic statement, and the folio is unique per organization and type in the database (PR #23).
- **Double submit.** A technician has at most one timer per work order, enforced by the database. The approval of
  requests and purchase orders, the resending of invitations and the comments with attachments keep their button
  disabled while the request runs (PR #40).
- **External services.** A mail, in-app notification or webhook that fails or is dropped does not undo the operation:
  it is recorded in the audit log, at most once per organization and type every 10 minutes, and it is not retried.
  Mail servers, webhooks, SendGrid and push notifications have configurable time limits (PR #41).
- **Preventive maintenances.** An occurrence generates one work order at most, and editing a schedule replaces its
  pending jobs. An occurrence that generates no work order because its asset is archived or the creation failed, or
  that could not be scheduled, is recorded in the audit log (PR #39).

## 6. Web interface

- **Name and logos.** The web application is called Fierabras CMMS and has its own logos and icons (PR #4, #5). See
  [Inherited names](#10-inherited-names).
- **No commercial flow.** The subscription plans and payment screens, the trial notice and the upgrade buttons of the
  sidebar and of the company profile were removed (PR #4).
- **Request form.** The estimated start date and the estimated duration join the fields that each organization
  configures, and a hidden field is left out of the form and of the details; the due date, also of the list (PR #8).
- **Titles.** The web forms limit the title of requests, work orders, preventive maintenances and meter triggers to 64
  characters. The server does not enforce this limit (PR #9).
- **Request and work order.** Each one links to the other, for roles that can view it (PR #10).
- **Folio.** In Spanish, the identifier of requests and work orders is labeled "Folio" (PR #11).
- **Session and errors.** The user is told when the session expires, and a screen that fails shows a message with a
  reload button instead of a blank page (PR #43).
- **Roles.** The "Type" column of the list says whether the role is a default or a custom one (PR #49).
- **Languages.** The texts added by the fork exist in English and Spanish. The other languages show them in English.

## 7. Export and import

- **Work orders and requests** are exported as XLSX, with the filters and the order of the list. Whoever can see the
  list can export it, limited to the records that they see. The export of requests is new (PR #18). The first column
  of the work order export is the folio (PR #48).
- The other exports keep the CSV format of the original project. The export of part movements adds the origin, the
  user and the purchase order (PR #33).
- **Export and import work over plain HTTP**, not only over HTTPS or `localhost` (PR #45).
- **Imports** reject the rows that would change a closed or archived work order or an archived asset, or give a new
  reference to a disabled user or an archived asset. They keep the folio of the records they update (PR #23, #26,
  #35).

## 8. Operation

- **Docker Compose.** Every service restarts automatically. PostgreSQL, MinIO and the API have health checks; the API
  waits for PostgreSQL and MinIO, and NGINX for the API (PR #20).
- **Backup and restore.** The script uses the MinIO client of the image that the stack already uses, without
  downloading anything, and a restore that cannot load the data puts the previous database back. The PowerShell script
  was removed; on Windows, the script runs from WSL 2 (PR #20). See [Backup](Backup.md).
- **Profile and time limits.** The API starts with the `prod` profile by default in Docker, and the time limits of
  external services are set in `.env` (PR #44).
- **Optional HTTPS** for an internal network, with a self-signed certificate (PR #44). See
  [Set up TLS](Set%20up%20TLS.md).
- **Tests and continuous integration.** The integration test infrastructure, inherited with Testcontainers, was
  extended; the backend suite has more than 2,200 tests (PR #12, #17, #19, #46). The continuous integration only runs
  the backend tests and the frontend build: it publishes no images and deploys nothing (PR #21). See
  [Run tests](Run%20tests.md).

## 9. Known limitations

- **Imports that update records.** A row with the ID of an existing record overwrites it: fields that the file leaves
  empty are cleared, with exceptions such as the category and the location, and lists such as the assigned users are
  replaced. This applies to the six imports. Do not import an exported file back.
- **Files exported in Spanish are not read back.** The import does not recognize the translated values. A status or a
  priority that it does not recognize becomes "open" or "none" without an error.
- **Import of preventive maintenances.** The start date may end up one day earlier, and the "required signature"
  column is not read. Check both after importing.
- **One official address.** The server accepts the WebSocket only from the address of `PUBLIC_SERVER_URL`. From any
  other address, live notifications, exports and imports do not work.
- **Changing a password** does not invalidate the tokens already issued. A token lasts 14 days and can be renewed.
  Changing `JWT_SECRET_KEY` closes every session.
- **Server stopped.** The work order of a preventive maintenance with a daily, weekly, monthly or yearly schedule that
  falls due while the server is stopped is not generated afterwards.
- **Expired token.** The API answers HTTP 403 with an empty body to an expired or invalid token. The API key of a
  disabled user gets the same answer.

## 10. Inherited names

Some technical names and default texts come from the original project and remain in use:

| Where | Names |
|---|---|
| Docker Compose project and volumes | `atlas-cmms`, `atlas-cmms_postgres_data`, `atlas-cmms_minio_data` |
| Containers | `atlas_db`, `atlas-cmms-backend`, `atlas-cmms-frontend`, `atlas_minio`, `atlas_nginx` |
| Database and bucket | `atlas`, `atlas-bucket` |
| Backup script and its folder | `atlas-backup.sh`, `atlas_backups` |
| Default brand of the server (used in emails) and contact data of the default brand | Those of the original project. `BRAND_CONFIG` replaces them |
| API documentation, other documents of `dev-docs/` | They name the original project |

They are technical identifiers and historical references, not a claim on the trademarks of the original project: see
[`NOTICE.md`](../NOTICE.md).
