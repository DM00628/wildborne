# Art direction

**Look:** a painted storybook. Broad readable shapes, brushy colour, soft haze, one warm accent.

- **Shape:** large simple silhouettes. Cats are recognisable at 20 metres by build, ears, tail and markings.
- **Colour:** shadows lean blue-green, light leans amber. Colour, not outlines, separates planes. Saturated teal belongs only to whisper-stones and scent trails.
- **Light:** drawn from the clock. Dawn haze, high soft noon, long amber dusk, readable blue night with fireflies.
- **Surface:** vertex colours and procedural brush noise in shaders. There are no image textures on the models.
- **Motion:** weight before flourish. Tails and ears carry feeling. "Reduced" motion stops the title camera, the sprint zoom and pulsing warnings, and calms the wind.
- **Seasons:** one `autumn` value shifts the whole forest across a sixteen-day year.

## Interface
Night-pine panels, moonlit text, one ember accent, leaf-shaped corners. Colours and widgets live in `game/scripts/ui/look.gd`; do not define new ones elsewhere. Text on world imagery always has an outline or panel. Touch areas are at least 66 px across on the design canvas, a little larger than the drawn circle.

## Sound
Synthesised, sparse and close. Pads and harp by day, flute and owl by night; ambience beds blend by distance to river, falls and grove. Silence is allowed.

## Budgets

| | High | Low (phones) |
|---|---|---|
| Triangles on screen | 1.2 million | 350,000 |
| Draw calls | 500 | 300 |
| Render scale | 100% | 66% |
