---
name: procedural-environment
description: "Procedural environment creation for Wildborne. Use when changing terrain, plants, water, sky or weather."
---

# Procedural environment creation

## Purpose
Grow a believable forest from code, cheaply.

## Workflow
1. Shape land in `terrain.gd`; keep places flat enough and paths gentle.
2. Add plants through `_multi` in `world.gd`, in chunks.
3. Use the shared shader values: wind, night, wetness, autumn, player position.
4. View it at dawn, noon, dusk and night, in rain and in autumn.

## Technical standards
- Scatter uses a fixed seed, so the world is the same for everyone.
- Nothing blocks a path or a quest location.
- Low quality must thin or shorten anything numerous.

## Validation
- Playthroughs still reach every place.
- `scripts/perf_test.js` is inside budget.

## Tools
`scripts/shots.sh`, `scripts/perf_test.js`
