#!/usr/bin/env python3
"""Draws the hand-lettered Wildborne wordmark and app icon as original SVG strokes."""
import os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "icons")
L = { # each letter: (advance, [paths]) on a 100-unit cap height
 "W": (112, ["M4 6 C12 30 20 66 30 96 C38 72 46 48 54 30 C62 52 70 76 80 96 C88 66 96 34 108 2"]),
 "I": (34, ["M17 34 C15 54 16 76 18 96", "M17 12 L18 13"]),
 "L": (36, ["M14 -4 C12 30 12 62 14 80 C16 94 24 98 32 92"]),
 "D": (74, ["M58 -6 C56 30 56 66 60 96", "M57 58 C48 34 14 36 10 66 C8 98 46 104 57 74"]),
 "B": (74, ["M14 -6 C12 30 12 66 14 94", "M14 62 C24 34 62 36 62 68 C62 100 24 104 14 80"]),
 "O": (72, ["M36 38 C12 38 4 60 10 78 C18 102 56 102 62 74 C66 52 54 38 36 38"]),
 "R": (52, ["M14 38 C16 58 16 78 15 96", "M15 60 C22 42 36 34 46 42"]),
 "N": (70, ["M12 38 C14 58 14 78 13 96", "M13 62 C22 34 52 32 54 58 C55 74 54 86 60 96"]),
 "E": (66, ["M10 68 C28 70 54 68 56 58 C54 34 18 32 10 62 C6 92 36 106 58 86"]),
}
x, out = 0, []
for ch in "WILDBORNE":
    adv, ps = L[ch]
    for p in ps: out.append(f'<path transform="translate({x} 0)" d="{p}"/>')
    x += adv
leaf = f'<path d="M{x-6} 20 C{x+10} -10 {x+44} -14 {x+58} -20 C{x+58} 6 {x+34} 34 {x-6} 20 Z" fill="#f0a94b"/>'
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="-14 -26 {x+90} 144" width="{(x+90)*2}" height="288">
<g fill="none" stroke="#0b1718" stroke-opacity="0.45" stroke-width="17" stroke-linecap="round" stroke-linejoin="round" transform="translate(2 4)">{''.join(out)}</g>
<g fill="none" stroke="#f6eed8" stroke-width="10.5" stroke-linecap="round" stroke-linejoin="round">{''.join(out)}</g>{leaf}</svg>'''
open(os.path.join(R, "logo.svg"), "w").write(svg)
icon = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1c2b52"/><stop offset=".55" stop-color="#46507f"/><stop offset="1" stop-color="#e08a5a"/></linearGradient></defs>
<rect width="512" height="512" fill="url(#g)"/>
<circle cx="256" cy="214" r="118" fill="#f6eed8"/>
<path d="M0 400 L50 290 L92 372 L140 250 L196 380 L240 330 L300 392 L356 262 L404 366 L452 280 L512 396 V512 H0Z" fill="#20413f"/>
<path d="M0 452 Q130 398 256 430 T512 440 V512 H0Z" fill="#0d1f20"/>
<path d="M176 452 C158 378 172 318 200 286 C186 262 180 222 184 176 L226 212 C246 204 268 204 288 212 L330 176 C334 222 328 262 312 286 C342 322 354 380 336 452 Z" fill="#0d1f20"/>
<path d="M330 440 C392 436 410 392 392 344 C424 392 412 462 336 468Z" fill="#0d1f20"/>
<ellipse cx="229" cy="250" rx="13" ry="16" fill="#f0b84b"/><ellipse cx="284" cy="250" rx="13" ry="16" fill="#f0b84b"/>
<ellipse cx="229" cy="250" rx="4" ry="13" fill="#0d1f20"/><ellipse cx="284" cy="250" rx="4" ry="13" fill="#0d1f20"/>
<circle cx="92" cy="410" r="6" fill="#ffd66b"/><circle cx="428" cy="396" r="7" fill="#ffd66b"/><circle cx="386" cy="300" r="4" fill="#ffd66b"/><circle cx="130" cy="322" r="4" fill="#ffd66b"/>
</svg>'''
open(os.path.join(R, "icon.svg"), "w").write(icon)
