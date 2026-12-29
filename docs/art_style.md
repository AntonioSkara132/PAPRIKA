# Art style for new rooms and sprites

What the author approves and rejects (learned on the flagship rooms, 2026-12-20/21).

- **Match the game's existing maps.** A concept that "looks good but is too
  different from the rest of the game art" is rejected: no soft glows, blur,
  gradients or painterly detail (one rejected concept had ~42,000 colours).
- **The game's palette only**, snapped at the end, about 24–40 colours per room:
  outline `#1c1730`, navy `#2c345c` / light `#465284` / shadow `#1e2240`,
  gold `#f6c840` / dark `#b28022` / highlight `#fffade`, white `#f6f4ec`.
  Extract more from existing sprites and maps when needed.
- **Flat shading**: 2–3 tones per surface (light top, base, dark front), dark
  outline on objects, lights as small bright clusters with a 1–2 px hard halo.
- **3/4 view**, not flat top-down: walls, machines and props show their front
  face and their top, like the buildings and characters.
- **Inspiration**: the Istrator ship interior in `maps/smokva.tmj` (navy floors
  with gold dots, cream decks, thin gold outlines) for Republic ships; the
  Skoljka and Kalafat maps for detail level. Reuse existing props where they
  fit (Artichoke's `republic_cannon.png` for ship guns).
- **Fighting rooms** need clear, open floor; rooms where soldiers fight can be
  rough (bare steel, scorch marks, casings).
- Room concepts drawn by scripts in `tools/create_*_concept.py` should have a
  `build()` returning the image, so `tools/build_flagship_world.py` (or a
  world's builder) can use the approved drawing as the area itself.
- **Town maps** (learned on Dijkhaven, 2026-12-23): buildings from the front, a quiet
  16-pixel checkered ground, few windows, as on the Bavarin and Otpornik maps. Angled
  houses and textured ground were rejected as another game's style. A happy town gets
  bright, warm colours; muted ones were "too depressing", and all-teal was too watery.
