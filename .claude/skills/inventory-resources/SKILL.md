---
name: inventory-resources
description: "Inventory and resource systems for Wildborne. Use when adding items, gathering, sharing or the larder."
---

# Inventory and resource systems

## Purpose
Keep carrying meaningful: a cat has one mouth.

## Workflow
1. Add the item to `ITEMS` and `CARRY` in `game.gd`.
2. Give it a source, a use for the player and a use for others.
3. Show it in the HUD and journal.
4. Decide how it returns.

## Technical standards
- All changes go through `add_item`, which returns what was really added.
- Carry limits stay small.
- The larder stays between 0 and 20.

## Validation
- Unit tests for carry limits and damaged saves pass.
- Item count survives save and reload.

## Tools
`game/tests/unit.gd`
