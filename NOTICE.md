# NOTICE — Fierabras CMMS (community fork of Atlas CMMS)

This NOTICE documents modifications made to the Atlas CMMS source code and is
provided to comply with the terms of the GNU Affero General Public License
v3.0 (AGPLv3) under which this fork is distributed.

## Origin and original copyright

This software is a **fork of Atlas CMMS** maintained at
<https://github.com/Grashjs/cmms> by INTELLOOP LLC. All original copyright,
trademark, and other notices are preserved. This fork is distributed
**only** under the GNU AGPLv3 provided in [`LICENSE`](./LICENSE)
(AGPL-3.0-only).

## Status

- **Unofficial** community fork. Not affiliated with, endorsed by, or
  sponsored by INTELLOOP LLC or Grashjs.
- **Date of modification:** 2026-08. Modified again in 2026-09 and 2026-11; the
  dates of each change are in [Summary of changes](#summary-of-changes).
- **License of the fork:** AGPL-3.0-only.

## Independent evolution

- Fierabras CMMS is derived from Atlas CMMS (`Grashjs/cmms`) up to commit
  `44069b69`.
- Since 2026-11-16 it evolves independently, without synchronization
  with upstream.
- The original attribution and all AGPLv3 obligations are retained
  (`LICENSE`, modification notices, and the §13 corresponding source offer).

## Summary of changes

The dates are those of the commit or of the merge into `fierabras-main`. "PR" is
a pull request of <https://github.com/fierabras/fierabras-cmms>. The behavior
that results from these changes, compared with Atlas CMMS, is described in
[Differences from Atlas CMMS](./dev-docs/Differences%20from%20Atlas%20CMMS.md).

### August 2026

Date: 2026-08-05 (commit `888bf32a`).

1. Added a local, deterministic AGPL licensing policy in
   `api/src/main/java/com/grash/service/LicenseService.java` that grants every
   `LicenseEntitlement` without contacting Keygen or requiring a license key/file.
2. In `api/src/main/java/com/grash/ApplicationInitializer.java`, every persisted
   `SubscriptionPlan` is given all `PlanFeatures` (idempotent upsert), and existing
   subscriptions are normalized to remove commercial seat limits and degradation.
3. In `api/src/main/java/com/grash/service/SubscriptionService.java`,
   `resetToFreePlan` now delegates to an AGPL policy that does not degrade
   subscriptions, preserves the historical plan and `paddleSubscriptionId`,
   and removes pending Quartz degradation jobs.
4. Added a public AGPLv3 corresponding-source endpoint
   `api/src/main/java/com/grash/controller/SourceController.java`
   (`GET /source`, exposed as `/api/source`), permitted in
   `WebSecurityConfig.java` without relaxing any other security rule.
5. Added `SOURCE_CODE_URL` / `SOURCE_REVISION` configuration
   (`application.yml`, `docker-compose.yml`, `.env.example`, `frontend/.env.example`).
6. Added a visible "Código fuente — AGPLv3" link in the frontend
   (`frontend/src/config.ts`, the login screen
   `content/pages/Auth/Login/Cover/index.tsx`, and the authenticated sidebar
   footer `ExtendedSidebarLayout/Sidebar/SidebarFooter/index.tsx`).
7. `docker-compose.yml` now builds local `fierabras/cmms-api:local` and
   `fierabras/cmms-frontend:local` images from this fork's source.
8. Added a fork section in `README.MD` and this `NOTICE.md`.
9. Added contract tests
   (`api/src/test/java/com/grash/service/LicenseServiceTest.java`,
   `api/src/test/java/com/grash/ApplicationInitializerTest.java`, and the
   `ResetToFreePlan` / `ApplyAgplSubscriptionPolicy` / `NormalizeExistingSubscriptions`
   sections of `SubscriptionServiceTest.java`).

### September 2026

| Date | Group | Change | Reference |
|---|---|---|---|
| 2026-09-23 | License and distribution | Removed `COMMERCIAL_LICENSE.MD`: the fork is distributed only under the AGPLv3. `LICENSE` is unchanged | commit `b12af02f` |
| 2026-09-23 | License and distribution | Removed a generated repository listing that the fork had added in August | PR #2 |
| 2026-09-23 | License and distribution | New subscriptions of a self-hosted installation follow the AGPL policy; plan screens limited to the cloud mode | PR #3 |
| 2026-09-24 | Web interface | Removed the subscription plans and payment screens, the trial notice and the upgrade buttons of the sidebar and of the company profile; the web application is named Fierabras CMMS. In `home/`, removed the pricing pages and changed the name and the logos | PR #4 |
| 2026-09-25 | Web interface | New logos and icons | PR #5 |
| 2026-09-25 | Operation | Corrected the path of a Liquibase changelog; added the icons of the web manifest | PR #6 |

### November 2026

| Date | Group | Change | Reference |
|---|---|---|---|
| 2026-11-16 | License and distribution | Declared the independent evolution of the fork; `CLOUD_VERSION` set from Docker Compose | PR #7 |
| 2026-11-17 | Web interface | Configurable request fields, 64-character titles, links between a request and its work order, "Folio" label in Spanish | PR #8 to #11 |
| 2026-11-18 | Tests | Testcontainers updated; tests aligned with the AGPL policy | PR #12 |
| 2026-11-18 | Security and access | Role and permission rules, work order closing rules on the server, invitation required to sign up with a role, permission of the urgent work order count, super administrator configured by environment variables | PR #13 to #16 |
| 2026-11-19 | Tests | Tests of the authorization of requests | PR #17 |
| 2026-11-19 | Export and import | XLSX export of work orders and requests; added the library fastexcel (Apache-2.0) | PR #18 |
| 2026-11-20 | Tests | Integration test infrastructure and guide | PR #19 |
| 2026-11-20 | Operation | Restart policies, health checks, backup and restore script; continuous integration of the fork | PR #20, #21 |
| 2026-11-21 | Persistence and deletion | Rejection of the deletion of records in use, audit log; protection of organizations, users, work orders, categories and customers | PR #22, #24 to #27 |
| 2026-11-21 | Reliability | Atomic and unique folios | PR #23 |
| 2026-11-22 | Persistence and deletion | Protection of files, requests, portals, assets, locations and meters; archiving of assets | PR #28 to #31 |
| 2026-11-23 | Persistence and deletion | Protection of inventory and purchasing records | PR #32 |
| 2026-11-25 | Persistence and deletion | Part ledger, preventive maintenances and templates, imports, demo data and automations, foreign keys and indexes, organization purge script | PR #33 to #36 |
| 2026-11-25 | Security and access | Permission to update records through an import | PR #37 |
| 2026-11-26 | Security and access | API keys of disabled users; user loaded on every request | PR #38 |
| 2026-11-26 | Reliability | Preventive maintenance scheduling; double submit | PR #39, #40 |
| 2026-11-27 | Reliability | Time limits and failures of mail, notifications and webhooks | PR #41 |
| 2026-11-27 | Product scope | Removed the administration of request portals from the web application | PR #42 |
| 2026-11-28 | Web interface | Session token out of the browser console, error screen, notice of an expired session | PR #43 |
| 2026-11-28 | Operation | `prod` profile and time limits in Docker Compose; optional HTTPS | PR #44 |
| 2026-11-28 | Export and import | Export and import over plain HTTP | PR #45 |
| 2026-11-28 | Tests | Persistence tests that compare the kept data | PR #46 |
| 2026-11-29 | Web interface | Refresh of edited locations, location column of requests, Spanish texts of the exports; type column of roles | PR #47, #49 |
| 2026-11-29 | Export and import | Folio in the first column of the work order export | PR #48 |
| 2026-11-29 | Documentation | Rewrote `README.MD`, extended this `NOTICE.md` and added `dev-docs/Differences from Atlas CMMS.md` | this change |

## Corresponding Source (AGPLv3 §13)

The exact Corresponding Source for the deployed revision is offered to users
interacting with this software remotely:

- `SOURCE_CODE_URL`: public repository URL of this fork.
- `SOURCE_REVISION`: exact deployed commit or tag.
- A visible link labeled "Código fuente — AGPLv3" appears both on the
  unauthenticated login screen and in the authenticated app layout.
- A public endpoint `GET /api/source` returns
  `{ "license": "AGPL-3.0-only", "sourceCodeUrl", "revision", "correspondingSourceUrl" }`.

## Trademarks

"Atlas CMMS", the Atlas CMMS logo, and related identifiers are trademarks of
their respective owners and are **not** licensed under the AGPLv3. This fork
retains them only as historical attribution and operational references until
a distinguishable identity replaces them. The fork is not presented as an
official product of INTELLOOP LLC or Grashjs.

## No warranty

This program is free software: you can redistribute it and/or modify it under
the terms of the GNU Affero General Public License as published by the Free
Software Foundation, either version 3 of the License, or (at your option) any
later version.

This program is distributed in the hope that it will be useful, but WITHOUT
ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
FOR A PARTICULAR PURPOSE. See [`LICENSE`](./LICENSE) for the full text and
the complete disclaimer of warranty.
