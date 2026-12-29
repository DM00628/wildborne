---
name: rpg-progression
description: "RPG mechanics and progression for Wildborne. Use when changing needs, skills, reputation, combat or temperament."
---

# RPG mechanics and progression

## Purpose
Reward the way someone chooses to live.

## Workflow
1. State the behaviour being encouraged.
2. Change the constant in `game.gd` or the actor.
3. Check the first ten minutes and a five-day stretch.
4. Update the table in GAME_DESIGN.md.

## Technical standards
- Skills rise by use, never by menu points.
- No need can kill; health has a floor of 12 from hardship.
- Every value is clamped, and restored by `from_dict`.

## Validation
- Unit tests for limits and levels pass.
- The automated player finishes without fainting repeatedly.

## Tools
`game/scripts/core/game.gd`, `scripts/test.sh`
