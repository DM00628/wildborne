---
name: software-security
description: "Software security for Wildborne. Use when handling saves, input, dependencies, headers or debug tools."
---

# Software security

## Purpose
Protect players by needing nothing from them.

## Workflow
1. List what new data enters and who controls it.
2. Check type, range and size at the edge.
3. Add a damaged-input test.
4. Search the change for secrets and personal details.

## Technical standards
- No secrets, tracking or outside requests.
- The content policy never gains `unsafe-eval` or outside hosts.
- Debug features need `?debug=1`.
- New dependencies need a reason and an entry in ASSET_LICENSES.md.

## Validation
- Damaged-save tests pass.
- The browser reports no policy violations in play.

## Tools
`game/tests/unit.gd`, SECURITY.md
