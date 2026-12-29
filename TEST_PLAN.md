# Test plan and results

Last full run: 29 December 2026, version 0.3, Apple M5 Pro, macOS 27.2, Google Chrome.

## Verified

| Check | How | Result |
|---|---|---|
| Logic, story graph, save handling, damaged saves, licences | `tests/unit.tscn` | Pass |
| Real key events for move, talk, reply, pause | `tests/keys.tscn` | Pass |
| Whole story, all three outcomes, allegiance, save and reload | `tests/playthrough.tscn` using real input actions | Pass |
| Launch, creation, walking, talking, saving, reload, offline start | Chrome, `browser_test.js` | Pass, starts in about 3 s from a local server |
| Touch: stick, Use button, conversation, layout | Chrome emulating an 844×390 phone, `mobile_test.js` | Pass |
| Frame rate, High, 1280×720 | Chrome on this Mac | 120 fps visible, 60 fps in the capped hidden browser |
| Frame rate, Low, CPU slowed four times | Chrome, `perf_test.js`, four places | 60 fps (its cap), at most 325,000 triangles and 278 draws |
| Installability | Chrome's own checks | No faults in the app; the test profile is private, so the install itself was not performed |
| Update prompt and reload | Built-in browser | Pass |
| Hosting in a sub-folder without custom headers | Plain local server | Pass, page policy still enforced |
| Mac app | Exported and started without a window | Pass |

## Not verified

| Capability | Why it matters |
|---|---|
| Real phones and tablets | The figures above use this Mac's graphics chip. **The 30 fps phone target is not proven.** |
| Safari, Firefox, Edge | Expected to work from published support; never run |
| Physical gamepad | Bindings exist; no hardware was tried |
| Sound judged by ear | Files play without error; nobody has listened to the mix |
| Installing to a home screen | Needs a published https address |
| Long sessions and total memory | Script memory was 24 MB after a short session; engine and graphics memory were not measured |
| Windows and Linux programs | Exported; never started |
| CI workflow | Its syntax parses; it has never run on GitHub |
| A public address | Not deployed |
| Play time and difficulty with people | Only an automated player has finished the story |

## Before each release
1. `scripts/test.sh`
2. `scripts/build_web.sh`, serve it, then run the three browser snippets one at a time
3. Look at the screenshots in `test-results/`
4. Publish, then `node scripts/check_site.mjs <url>`
5. On the live address: play to Briarwatch, reload, install, go offline, reopen
6. One phone: ten minutes, note frame rate and heat

## Target devices
Phones: Snapdragon 7-series or iPhone 12 and newer, 30 fps on Low. Laptops with integrated graphics: 30 fps on Medium.
