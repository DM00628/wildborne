---
name: quadruped-animation
description: "Quadruped rigging and animation for Wildborne. Use when changing gaits, poses, tails, ears or the skeleton."
---

# Quadruped rigging and animation

## Purpose
Make movement feel like a cat with weight.

## Workflow
1. Find the pose target or gait in `cat_model.gd`.
2. Tie stride length to speed so feet do not slide.
3. Blend towards targets; never snap.
4. Capture still, walk, trot, sprint, crouch, leap, climb, swim, sit, sleep and eat.

## Technical standards
- Walk is four-beat; trot pairs diagonal legs; the sprint is a bound.
- Smoothing uses `1 - exp(-dt * rate)`, so it is the same at any frame rate.
- Tail and ears show mood.

## Validation
- Every pose reviewed in the sheet.
- Movement checked in the running game at 30 and 60 fps.

## Tools
`scripts/sheet.sh`, `scripts/shots.sh`
