---
name: game-design-planning
description: "Game design and production planning for Wildborne. Use when planning a feature, milestone or change to scope or the core loop."
---

# Game design and production planning

## Purpose
Keep every feature tied to a pillar and small enough to finish.

## Workflow
1. Name the pillar in GAME_DESIGN.md it serves; if none, drop it.
2. Write what the player does, what changes, and what is remembered.
3. Cut to the smallest version that can be played this milestone.
4. List it in TASKS.md, with anything it depends on.
5. After building, play it, then keep, change or remove it.

## Technical standards
- No feature without a visible consequence.
- Hardship slows the player; it never deletes progress.
- Numbers live in data or named constants.

## Validation
- It can be seen in the running game.
- A playthrough route still finishes the story.
- GAME_DESIGN.md, TASKS.md and CHANGELOG.md agree with the game.

## Tools
`scripts/test.sh`, `scripts/shots.sh`
