---
name: pwa-packaging
description: "PWA packaging for Wildborne. Use when changing the manifest, icons, service worker or offline behaviour."
---

# PWA packaging

## Purpose
Make the game installable, offline and safe to update.

## Workflow
1. Edit files in `game/web`, never in `build`.
2. Build, then load twice.
3. Go offline and reload.
4. Build a changed version and check the update prompt.

## Technical standards
- One cache per version; versions never mix.
- Never replace a running game without consent.
- All paths are relative, so any sub-folder works.

## Validation
- Offline start passes in `browser_test.js`.
- Chrome reports no install errors apart from private browsing.

## Tools
`scripts/build_web.sh`, `scripts/serve.mjs`
