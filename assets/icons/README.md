# Icons

A set drawn for the project. The binding constraint is that these icons sit
beside the expressive serif — **Spectral** when they were drawn, IBM Plex Serif
since 2026-12-01; Barlow is forgiving, a serif is not.

Shared parameters, fixed before anything is drawn:

- uniform stroke weight, thin to medium
- rounded terminals with a **small** radius — softness lives in the stroke's
  cut, not in the silhouette
- geometrically precise forms, never bulbous
- vertical proportions, not squat: Spectral, beside which they were drawn,
  has a slender x-height to ascender ratio, and wide low icons read as
  belonging to another system; a new icon is checked beside IBM Plex Serif
- optical weight slightly lighter than adjacent text, so an icon reads as signal
  rather than as a word

Draw them **beside the text they will live in**, not on an isolated grid.
Declarative SVG using colour roles, so icons follow palette and theme
transitions. Draw the ~10 always-present symbols first; start from an existing
set for the rest.

The Bioma logo is worth doing early: it fixes the shape language the rest of the
set must obey, and drawing icons before it means drawing them twice.
