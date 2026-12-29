---
name: npc-intelligence
description: "NPC intelligence for Wildborne. Use when changing needs, choices, memory, gossip or movement of cats."
---

# NPC intelligence

## Purpose
Make cats act for reasons a player can guess.

## Workflow
1. Change `npc_mind.gd` or `sim.gd`; the body only follows.
2. Add data to `characters.json` before adding code.
3. Write a unit test for the rule.
4. Simulate several days and read the chronicle.

## Technical standards
- Minds never touch the scene.
- One mind reconsiders per step; cost stays flat.
- A quest character stays where the story says.
- No outside AI service.

## Validation
- Unit tests pass.
- Over simulated days the larder neither stays empty nor stays full, and no cat repeats one action all day.

## Tools
`game/tests/unit.gd`, NPC_AI_DESIGN.md
