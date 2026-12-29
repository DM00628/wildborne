---
name: performance
description: "Performance optimisation for Wildborne. Use when frame rate, load time, memory or download size matters."
---

# Performance optimisation

## Purpose
Hold 30 fps on a mid-range phone.

## Workflow
1. Measure first with `perf_test.js`; note place, draws and triangles.
2. Find whether triangles, draws, pixels or script is the limit.
3. Change one thing and measure again.
4. Keep the change only if the numbers moved.

## Technical standards
- Budgets are in ART_DIRECTION.md.
- Repeated things use MultiMesh.
- No allocation-heavy loops each frame.
- The download stays under 12 MiB, and no file exceeds 25 MiB.

## Validation
- Before and after figures are recorded.
- Emulation is never reported as a phone result.

## Tools
`scripts/perf_test.js`, `scripts/build_web.sh`
