---
name: level-design
description: "Level design for Wildborne. Use when adding or moving a place, path, landmark or secret."
---

# Level design

## Purpose
Guide players by sight and curiosity.

## Workflow
1. Decide what is seen first, what draws the eye next, and what is found last.
2. Add the place to `PLACES` and join it with `PATHS`.
3. Give it a landmark visible from a neighbouring place.
4. Walk to it from two directions in the game.

## Technical standards
- Every place offers something: a story, a resource, a view or a shelter.
- A quest target is reachable without climbing, unless the story teaches climbing first.
- There is always a way out of water and hollows.

## Validation
- All three playthrough routes pass.
- Screenshots taken from the approach, not from above.

## Tools
`scripts/shots.sh` with `go x z yaw`
