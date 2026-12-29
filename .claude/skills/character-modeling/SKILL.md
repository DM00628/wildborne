---
name: character-modeling
description: "3D character modelling for Wildborne. Use when changing how cats or animals look."
---

# 3D character modelling

## Purpose
Build expressive animals from code as one skinned mesh each.

## Workflow
1. Change parameters or lofts in `cat_model.gd`.
2. Render the comparison sheet and look at it from front, side and moving poses.
3. Check extremes: smallest and largest build, legs, tail, ears and muzzle.
4. Look at it again in the world at 5 and 20 metres.

## Technical standards
- One mesh and one material per animal.
- Keep successive loft rings aligned, or limbs twist at the joints.
- Cats must be told apart by silhouette, not only colour.
- Realistic feline proportion; no human expression or clothing.

## Validation
- `scripts/sheet.sh` output reviewed by eye.
- Triangle use stays inside the ART_DIRECTION.md budget.

## Tools
`scripts/sheet.sh`, `game/tests/cat_sheet.gd`. Blender is not installed and is not needed.
