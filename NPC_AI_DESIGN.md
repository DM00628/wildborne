# How the cats think

No external service or language model is used. Everything runs on the player's device.

## Layers
1. **Mind** (`game/scripts/core/npc_mind.gd`): pure data and logic, no scene access, so it can be tested alone.
2. **Simulation** (`sim.gd`): advances every mind, the larder and chance meetings, whether or not the player is near.
3. **Body** (`game/scripts/actors/npc.gd`): walks where the mind wants to be. It never decides anything.

## A mind holds
- **Traits**, 0 to 1: warmth, bold, curious, duty.
- **Needs**, 0 to 1: hunger, rest, social, duty.
- **Bonds**: trust and fondness, −100 to 100, for the player and every other cat.
- **Memories**: at most 24 of `{kind, about, value, day, heard_from}`. Salience is `|value| × 0.86^days`, times 0.6 if second-hand. When full, the least salient is forgotten.
- **A personal goal** that progresses with work or hunting. Finishing it is announced and remembered by the others.

## Choosing what to do
Each option (sleep, eat, work, hunt, patrol, socialize, shelter, wander, approach the player) gets a score from needs, traits, hour, weather and larder stock. The highest wins, with a bonus for finishing what was started. Night lowers daytime options; Duskveil keeps opposite hours. One mind reconsiders every quarter second, so cost stays flat as the cast grows.

## Gossip
When two cats talk, the teller shares its most vivid memory the listener does not know. The listener weighs it by trust in the teller: `0.35 + trust / 200`, held between 0.05 and 0.75. A rumour from a disliked cat barely lands. This is how a lie or a kindness reaches cats who were not there.

## Dialogue
Story conversations come from `game/data/story.json` when their conditions hold. Otherwise a cat improvises from its strongest memory of you, mood, need, weather and the larder.

## Unscripted events
Quarrels, friendships, an empty or refilled larder, and finished goals all arise from the simulation. The journal's chronicle keeps the latest 14.

## Limits
Steering avoids obstacles locally; there is no global path search, so a cat that is stuck for 1.2 seconds chooses a new destination. Cats have no family trees, ageing or factional politics yet.
