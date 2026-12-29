---
name: gameplay-testing
description: "Automated gameplay testing for Wildborne. Use when adding tests or checking a change."
---

# Automated gameplay testing

## Purpose
Prove the game works by playing it.

## Workflow
1. Put rules in `unit.gd`.
2. Put routes in `playthrough.gd`, using real input actions.
3. Use `--fixed-fps 60`, so tests run faster than real time and repeat.
4. See a new test fail once before trusting it.

## Technical standards
- Tests use their own save slot.
- Every process has a time limit.
- Browser tests run alone, in a hidden browser.
- Report failures with their output.

## Validation
- `scripts/test.sh` exits 0.
- TEST_PLAN.md separates verified from not verified.

## Tools
`scripts/test.sh`, `scripts/browser_test.js`
