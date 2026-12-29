---
name: browser-accessibility
description: "Browser compatibility and accessibility for Wildborne. Use when changing the page shell, input, text or browser support."
---

# Browser compatibility and accessibility

## Purpose
Let more people play, on more machines, and explain clearly when they cannot.

## Workflow
1. Check support for the feature on MDN before using it.
2. Test a real browser, then an emulated phone.
3. Turn on Reduced motion and the largest text.
4. Play a stretch by keyboard alone.

## Technical standards
- Needs WebGL 2 and `DecompressionStream`: Chrome 80, Firefox 113, Safari 16.4.
- Never rely on colour alone.
- Never bind Ctrl.
- Every failure tells the player what to do next.

## Validation
- `scripts/browser_test.js` passes.
- Untried browsers are listed as not verified in TEST_PLAN.md.

## Tools
Playwright, https://developer.mozilla.org
