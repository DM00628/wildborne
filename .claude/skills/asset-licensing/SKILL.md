---
name: asset-licensing
description: "Asset licensing verification for Wildborne. Use when adding any font, sound, model, image, code or name."
---

# Asset licensing verification

## Purpose
Ship only what we have the right to ship.

## Workflow
1. Prefer making it in code.
2. Otherwise read the licence at its source and save the address.
3. Add it to ASSET_LICENSES.md before committing.
4. Add any required notice to Credits.

## Technical standards
- Accept CC0, CC BY, MIT, BSD, Apache 2.0, OFL.
- Refuse non-commercial, no-derivatives, unknown origin, or material from other games.
- Search new proper names for clashes.

## Validation
- Every file in `game/assets` and `game/icons` has an entry.
- The licence test passes.

## Tools
ASSET_LICENSES.md, `game/tests/unit.gd`
