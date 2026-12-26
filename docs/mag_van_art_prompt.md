# The mag-van's painting

The truck in the first boss fight is a 3D model that wears one flat picture. The
picture in the game is drawn by a script (`tools/make_mag_van_texture.py`). This
prompt is for painting a better one over it.

1. Use Nano Banana 2.1 at 2K, 16:9. Attach `mag_van_template.png` first (it is in
   `art_source/tilesets/cinder_ward/`), then `sergeant.png`, the finished
   character sheet of the Escort Sergeant.
2. Paste the whole block below.
3. Lay the result over the template and check that every part is still in its place.
   Small shifts are fine. If a part moved, grew or went missing, ask in the same
   chat: "Keep everything exactly as it is, and only put ... back where it is in the
   first attached picture."
4. Send the picture back in the thread as it came out, with the magenta left in. To
   put it in yourself, save it as
   `art_source/tilesets/cinder_ward/mag_van_painted.png` and run
   `python3 tools/make_mag_van_texture.py`. The model doesn't need building again.
   The burnt picture for the wreck is made from it too.

```text
Repaint the first attached picture. It is the flat texture sheet of one armoured hover truck for a dark cyberpunk action game (PlayStation 1 / Sega Saturn era), 16:9, at the largest resolution available.

THE MOST IMPORTANT RULE: keep the layout EXACTLY. All 8 drawings stay where they are, at the same size, with the same outline, facing the same way. Every window, rib, panel, hatch, stripe and black opening stays in the same place. The sheet is wrapped round a 3D model, so anything that moves will be wrong. Only make the surfaces richer and better drawn.

THE 8 DRAWINGS, all of the same truck, perfectly flat with no perspective:
Left, top: the truck from the side, nose to the left. Left, bottom: the truck from straight above, nose to the left. Middle, top: from the front. Middle, bottom: from the back. Right, from top to bottom: its roof gun turret from the side, from the front and from above, then the gun barrel.

THE LOOK: a heavy armoured prison transport belonging to a ruthless corporation. Matte navy-blue armour plates with bevelled edges, deep panel gaps, rivets and weld seams; gunmetal ribs and engine pods; near-black armoured glass with a few hard cyan reflections; crimson markings with the same split arrowhead mark; worn black and yellow warning stripes. Chipped paint with bare metal on the corners, rain streaks, a little rust, road dirt low down. The second attached picture is the officer who rides in it: use it ONLY to match the navy, crimson and metal colours. Do not draw any person.

Keep the long dark channel along the side and the dark slots empty: lights sit there in the game. Do not paint glowing lights, headlight beams, cast shadows or reflections of a place.

STYLE: crisp 32-bit pixel art, one consistent pixel size, hard edges, limited palette, evenly lit from above. No blur, no soft glow, no smooth gradients. No words, letters, numbers or logos other than the red arrowhead.

BACKGROUND: flat, solid, pure magenta (#FF00FF) everywhere outside the 8 drawings, exactly as in the first attached picture, right to the edges. No gradient, texture, shadow, lines or labels. Nothing on the truck is magenta, hot pink or bright purple.
```
