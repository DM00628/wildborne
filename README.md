# Wildborne: Whispers of the Forest

Live as a wild cat in a forest that remembers what you do. A single-player 3D role-playing game that runs in a web browser, with no account and no install.

This repository holds version 0.3, the **vertical slice**: one woodland region, five cats with their own lives, and one branching story with three outcomes.

**Play it now: <https://dm00628.github.io/wildborne/>**

## Play it locally

```bash
scripts/build_web.sh
```

```bash
node scripts/serve.mjs
```

Then open <http://localhost:8060>. The first script needs Godot 4.8 with its web export templates; see [DEPLOYMENT.md](DEPLOYMENT.md).

## Controls

| Action | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Move | W A S D or arrows | Left stick | Left thumb |
| Look | Mouse (click the forest first) | Right stick | Drag the right side |
| Leap | Space | A | Leap |
| Run flat out | Shift | Left stick press | Dash |
| Walk slowly | Alt | Gentle stick | Gentle stick |
| Crouch and stalk | C | B | Sneak |
| Pounce or swipe | Left click or F | X | Pounce |
| Talk, gather, drink | E | Y | Use |
| Follow a scent | Q | LB | Scent |
| Eat | R | D-pad up | Eat |
| Journal | J or Tab | Back | J |
| Pause | Esc or P | Start | II |

Climb by holding Leap while moving into a trunk or rock face. Progress saves by itself, in your browser only.

## Work on it

```bash
scripts/test.sh
```

| Read | For |
|---|---|
| [CLAUDE.md](CLAUDE.md) | Working rules and commands |
| [ARCHITECTURE.md](ARCHITECTURE.md) | How the code fits together |
| [GAME_DESIGN.md](GAME_DESIGN.md), [WORLD_LORE.md](WORLD_LORE.md), [NPC_AI_DESIGN.md](NPC_AI_DESIGN.md), [ART_DIRECTION.md](ART_DIRECTION.md) | What the game is |
| [ROADMAP.md](ROADMAP.md), [TASKS.md](TASKS.md), [CHANGELOG.md](CHANGELOG.md) | Where it is going |
| [TEST_PLAN.md](TEST_PLAN.md) | What has and has not been verified |
| [DEPLOYMENT.md](DEPLOYMENT.md), [SECURITY.md](SECURITY.md), [ASSET_LICENSES.md](ASSET_LICENSES.md) | Shipping it |
