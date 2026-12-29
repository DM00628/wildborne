# Deployment

The game is a folder of static files, `build/web`, about 10.4 MiB. It needs https and nothing else: no server code, database or keys.

**Status: published** on 29 December 2026 with GitHub Pages at <https://dm00628.github.io/wildborne/>, from <https://github.com/DM00628/wildborne>. Pushing runs the tests and a build but does not change the live game; publishing is always started by hand (Option B, step 3).

## One-time setup
1. Get Godot 4.8 stable and its export templates from <https://godotengine.org/download> and compare them with the published SHA-512 sums.
2. Put the editor at `tools/godot/Godot.app`, or set `GODOT` to its path. Install the templates through Godot's *Editor → Manage Export Templates*.
3. Install Node.js 18 or newer.

## Build and check

```bash
scripts/test.sh && scripts/build_web.sh
```

## Option A: Cloudflare Pages
Best fit: it applies `_headers`, has a generous free tier, and every file is under its 25 MiB limit. Needs a Cloudflare account.

By hand: *Workers & Pages → Create → Pages → Upload assets*, then drop in the `build/web` folder.

From a terminal, which downloads Cloudflare's tool and opens a sign-in page:

```bash
npx wrangler pages deploy build/web --project-name wildborne
```

## Option B: GitHub Pages
1. Push this repository to GitHub. On a free plan it must be public for Pages.
2. *Settings → Pages → Source: GitHub Actions*.
3. *Actions → Build → Run workflow*, tick **Publish to GitHub Pages**.

GitHub cannot send `_headers`. The page carries the same content policy itself; the other headers are lost.

## Option C: itch.io
Zip the contents of `build/web`, upload as HTML, 1280×720. It runs inside a frame, so installing and offline play may not work there.

## After publishing

```bash
gh run download <run-id> -n github-pages -D test-results/ci && mkdir -p test-results/ci/site && tar -xf test-results/ci/artifact.tar -C test-results/ci/site
```

```bash
node scripts/check_site.mjs https://dm00628.github.io/wildborne/ test-results/ci/site
```

Compare with the build GitHub made, not a local one: `engine.bin`, `index.pck` and `sw.js` differ slightly between machines.

Then follow "Before each release" in [TEST_PLAN.md](TEST_PLAN.md). Only share the address once that passes.

## Updates and rollback
Publish the new `build/web`. Players see "A new version is ready" and choose when to reload; saves are kept. To undo, use *Rollback* in Cloudflare, or run the workflow from the earlier commit.

Saves belong to an address. Moving to a new domain leaves players' saves behind, so settle the domain early.

## Desktop builds
```bash
mkdir -p build/desktop && scripts/godot.sh --headless --path game --export-release macOS "$PWD/build/desktop/Wildborne-macOS.zip"
```
Use `Windows` or `Linux` for the others, with the matching file name in `game/export_presets.cfg`. They are unsigned, so macOS and Windows will warn players until they are signed with paid developer accounts.
