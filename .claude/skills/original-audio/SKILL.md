---
name: original-audio
description: "Original audio creation for Wildborne. Use when adding or changing sounds, ambience or music."
---

# Original audio creation

## Purpose
Give the forest a voice, made from nothing borrowed.

## Workflow
1. Write the sound in `scripts/bake_audio.mjs`.
2. Bake it, then play it in the game through `Audio.play`.
3. Place ambience by distance in `audio_director.gd`.
4. Listen on headphones and on a phone speaker.

## Technical standards
- Synthesised only; no samples from elsewhere.
- Leave headroom; no clicks at loop points.
- Vary pitch slightly on repeated sounds, below 4 times nominal.
- Volume follows the Overall, Music and Sounds settings.

## Validation
- Files are measured for clipping and loop joins.
- A person has listened. Say so plainly if nobody has.

## Tools
`node scripts/bake_audio.mjs`
