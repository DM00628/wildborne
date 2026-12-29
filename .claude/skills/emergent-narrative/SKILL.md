---
name: emergent-narrative
description: "Emergent narrative for Wildborne. Use when writing quests, dialogue, consequences or unscripted events."
---

# Emergent narrative

## Purpose
Let consequences follow from what cats know.

## Workflow
1. Write the choice and who witnesses it.
2. Record it with a `memory:` effect, so gossip can carry it.
3. Add at least one later line that depends on it.
4. Add the route to `playthrough.gd` if it changes an ending.

## Technical standards
- No choice is labelled good or bad.
- Every node has a way out without conditions.
- Conditions and effects use the words in `story.gd` only.
- Follow the originality rule in WORLD_LORE.md.

## Validation
- The story graph test passes.
- All outcomes are reached by the playthroughs.
- Lines are read in the game for length and tone.

## Tools
`game/data/story.json`, `scripts/test.sh`
