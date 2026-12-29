# Security and privacy

## Today
- No accounts, analytics, advertising, cookies or outside requests. Nothing leaves the device.
- Saves stay in the browser's own storage. Clearing site data deletes them.
- **Content policy** allows scripts only from the site itself. No inline script and no `eval`; WebAssembly is allowed. Set by header and repeated in the page.
- **Saves are untrusted.** Types are checked, numbers clamped, sizes limited, unknown entries dropped. Unit tests load damaged files.
- **Supply chain:** the only shipped third-party code is Godot. Its download is checked by SHA-512 locally and in CI. There are no npm packages. CI actions are pinned to exact commits with minimal permissions.
- **Debug bridge** exists only with `?debug=1` and affects only the player's own game.
- No secrets are in the repository, and none are needed to build.

## Checks for each release
1. Search changes for keys, addresses and personal details.
2. Confirm the live site sends the policy and makes no outside requests.
3. Read Godot's release notes for security fixes.

## Before any multiplayer
Do not start without all of these:
- The server decides everything: position, inventory, reputation, combat. The browser only sends intentions.
- Every message is checked for shape, size and rate.
- Encrypted transport, short-lived sessions, no home-made password storage.
- Reporting, blocking and moderation before any free text. Many players will be children; get legal advice on children's privacy law first.
- Single-player saves are never accepted as proof of progress.
- A cost ceiling and a plan for abuse and denial of service.

## Reporting a problem
No contact address is published yet. The game is now public, so the owner should add one.
