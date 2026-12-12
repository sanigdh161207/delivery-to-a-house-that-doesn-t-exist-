# LightsOut • Jam asset brief

Scope is one house, three base rooms plus a repeatable store, one enemy, four pickup or hazard props, one delivery incident and one exit. Existing art and audio cover the playable route. **No external asset blocks a playthrough.** Aim for one custom rear view and sound design first. Nothing in the source shortlist below has been added to the game.

## Artist handoff

- **First choice — back.png.** Export one transparent 128 × 128 RGBA frame of the supplied ghost facing away. Match x=44–82, y=4–123 as closely as practical. Align the feet at y=123. Keep the same hair, torn hem and dress colours. No eyes, facial detail or lit outline. Place in demo_art/ and restart after import. The game automatically bypasses the temporary hair shader.
- **Optional — capture portrait.** The current capture is a 12× nearest-neighbour crop of the supplied frame. For finer facial detail, draw a separate 320 × 180 close-up with the eye near the centre, with the bottom 30 px quiet for restart text. Needs a small code hook before use.
- The Piskel is one still at 12 fps. A walk cycle, rig and side views are unnecessary for this chase. The ghost advances in darkness and freezes when visible. No changes needed to the source Piskel.
- If there is spare time, the next custom asset is the torch hand, 100 × 70 transparent PNG. Keep the light at (18,26), grip down-right and sleeve at the bottom. The current hand is already usable.

## Audio shortlist

Collect dry mono WAV one-shots for spatial cues, preferably 16-bit 44.1 or 48 kHz, and a quiet, seamless stereo OGG loop for ambience. These are proposed replacements or additions awaiting integration. The build retains its original synthetic cues.

| Priority | Deliverable | Suggested source |
| --- | --- | --- |
| First | 1 door creak, 1 slam, 1 room expansion groan | [rubberduck • metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx) |
| First | 3 distinct pursuit footfalls. Cut short mono variants and test left/right placement in darkness. | [mikeask • steps on wood](https://opengameart.org/content/steps-in-wood-floor) |
| First | 1 subdued interior loop. Leave room for steps and flicker cues. | [congusbongus • Abandoned passages](https://opengameart.org/content/abandoned-passages-horror-ambience-loop) |
| First | 1 figurine impact, 1 cell insertion, 1 torch switch. Audition small hits or record the clicks. | [Kenney • Impact Sounds](https://kenney.nl/assets/impact-sounds) |
| Next | 1 capture sting, 1 dying electrical buzz, 1 escape cue. Keep existing tones until the mix works. | Original recording or audition [epb9000 • Creepy Ambient Loop](https://opengameart.org/content/creepy-ambient-loop) for texture |
| Optional | 1 box rustle, 1 bell, 1 porcelain tap, 2 player footfalls distinct from pursuit | Team recordings or the impact and wood packs above |

## Additional visual scope

| Priority | Set | What to collect if replacing the demo |
| --- | --- | --- |
| Next | Gameplay props | 1 pizza box, 1 small gold figurine, 1 flashlight, 1 cell, 1 red bell and 1 red doll. Persistent red marks hazards. Keep the front note and exit legible. |
| Next | Interior | Red sofa, table and one reusable chair, bookcase, hanging lamp, window and curtain, stackable crate, kitchen cabinet and a pot. [Kenney Furniture Kit](https://kenney.nl/assets/furniture-kit) is a starting point for simple furniture. |
| Optional | Surface set | 8 textures in README.md. Keep the existing set unless a coordinated replacement is available. For worn timber, fabric and plaster, try [ambientCG](https://ambientcg.com/) and downsample the base colour to the listed sizes. |
| Optional | Wall art | 2 landscapes and a dark window view, each 96 × 64 PNG. Keep shadows muted so they do not compete with the ghost. |

Prefer GLB models in metres with a floor-centred pivot, low polygon counts, one material where possible, 64–256 px colour maps and no added collisions. Target a 1 × 2 m sofa, a 3 × 2 m dining group, 3 × 1 m counters and 1 m crate modules. Wrap pickup and hazard meshes in the Node3D scenes described in README.md. Other furniture needs placement in dressing.gd. Keep the doorway clear. A narrow corridor, lock, chains, key, new rooms or new interactions are outside this art pass.

## Source tracking

The linked Kenney and OpenGameArt listings identify these packs as CC0. [ambientCG licensing](https://docs.ambientcg.com/license/) also lists CC0. Save the specific asset page, author, original archive, license notice and any changes for each file selected. Check each file's listing and the jam rules before submission. [CC0 terms](https://creativecommons.org/publicdomain/zero/1.0/) cover reuse and modification. Do not assume the full contents of an asset site or the supplied ghost have that license.

| Asset used | Creator / source | License or permission | Changes |
| --- | --- | --- | --- |
| demo_art/ghost.png | Team-supplied ghost_piskel_128x128-20261211-163145.piskel | Team to record creator and provenance | Embedded PNG extracted verbatim. Temporary in-game shader on rear view only |
| Generated surfaces | Team-supplied LightsOut-DemoArt.zip | Team to confirm jam disclosure | Adapted materials, 3D handles and rug detailing |
| Other procedural art and sounds | Project scripts with ChatGPT and Codex assistance | Include the team’s jam disclosure | Generated at runtime |
