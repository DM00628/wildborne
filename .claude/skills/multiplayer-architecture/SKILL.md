---
name: multiplayer-architecture
description: "Multiplayer architecture (future) for Wildborne. Use when someone proposes multiplayer or online features."
---

# Multiplayer architecture (future)

## Purpose
Evaluate it honestly; do not build it yet.

## Workflow
1. Confirm Phase 6 is finished and players are asking for it.
2. Write the smallest useful version, for example visiting a friend's forest.
3. Estimate cost, moderation and legal duties.
4. Bring the owner a decision, with a do-nothing option.

## Technical standards
- The server decides everything.
- Browsers need WebSocket or WebRTC; raw UDP is unavailable.
- The simulation must first be repeatable from a seed.
- Single-player never depends on a server.

## Validation
- Every condition in SECURITY.md is met before any code.
- The owner has approved the running cost.

## Tools
SECURITY.md, https://docs.godotengine.org/en/stable/tutorials/networking/
