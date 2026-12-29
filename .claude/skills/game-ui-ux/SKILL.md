---
name: game-ui-ux
description: "Game interface and experience for Wildborne. Use when changing HUD, menus, dialogue or touch controls."
---

# Game interface and experience

## Purpose
Say what matters, then get out of the way.

## Workflow
1. Use the colours and widgets in `look.gd`.
2. Work with mouse, keyboard, gamepad and touch from the start.
3. Look at 1280×720, 844×390 and one tall window.
4. Try the largest text size.

## Technical standards
- Text on the world has an outline or panel.
- Focus is visible, and Esc or Back always works.
- Touch areas are at least 66 px across on the design canvas.
- Plain, short words; no blame in messages.

## Validation
- Screenshots at each size reviewed.
- `scripts/mobile_test.js` and `browser_test.js` pass.

## Tools
`scripts/shots.sh`, `scripts/mobile_test.js`
