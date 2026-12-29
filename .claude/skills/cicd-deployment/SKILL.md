---
name: cicd-deployment
description: "CI/CD and web deployment for Wildborne. Use when changing the workflow, hosting or a release."
---

# CI/CD and web deployment

## Purpose
Ship exactly what was tested.

## Workflow
1. Run the full local check.
2. Get the owner's clear yes before publishing or creating accounts.
3. Publish.
4. Run `check_site.mjs` on the live address and play it.
5. Record the result in TEST_PLAN.md and CHANGELOG.md.

## Technical standards
- Actions are pinned to commits, with least permission.
- Downloads are checked by SHA-512.
- Publishing is always started by a person.
- Never state that an address works before testing it.

## Validation
- The workflow is green on GitHub.
- `check_site.mjs` reports every file matching.

## Tools
`.github/workflows/build.yml`, `scripts/check_site.mjs`, DEPLOYMENT.md
