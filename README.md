# Delivery to a House That Doesn't Exist

Open `project.godot` in Godot 4.7.2 and press **F5**. The main scene is `layout/BlueprintHouse.tscn`. Read the porch note, deliver the pizza, then look for the glowing torch on the right-hand table in the main hallway.

Use WASD and mouse look, Shift to sprint, E to interact, 1 or 2 to select an inventory slot, Q to use the selected item, F to extend a lit torch cycle with a spare battery after the first blackout, Esc to close a panel or pause, and R to restart after a run.

The team-supplied blueprint defines the ground floor. The attic and basement are original layouts within the same footprint, connected at the entrances shown on the drawing. The architectural scenes are `layout/Ground.tscn`, `layout/Attic.tscn`, `layout/Basement.tscn`, and `layout/StairCore.tscn`. Open them individually for an overhead edit. Furnishings and interaction anchors are placed by `layout/BlueprintHouse.gd`.

Run the current layout check with `godot --headless --fixed-fps 60 --script res://layout/HousePlaythroughCheck.gd`. See [asset credits](assets/environment/provenance/CREDITS.md) and [local asset setup](PUBLIC_BUILD.md).

## Original LightsOut prototype

The following notes apply to `House.tscn` and its older tests. LOCAL_HANDOFF.md is the original prototype brief.

Face NOTE, press E and enter. Couch on left, torch on right, cell farther back. You start the chase cycle when you install the cell. Get through dining to the kitchen EXIT and press E in the light. No minimap. Memorize doorways. Each red object you brush against adds one store room before the kitchen. No interaction key needed. The ghost freezes during light. The torch stutters before darkness. Both cells drain continuously and switch automatically.

## Replacing the art

Import files in demo_art/ with the exact lowercase names below. Restart the running game after Godot imports them. The supplied ghost.png is required. The other files are optional. Opaque surfaces use the 3 by 2 BoxMesh face layout internally. Supply a single rectangular image per file. Integer multiples of these sizes work.

| File | Native pixels | Notes |
| --- | --- | --- |
| wall.png | 48 × 144 | Repeat horizontally. The bottom 0.86 m sits behind the boards. |
| panel.png | 64 × 56 | One tile of wainscoting |
| floor.png | 96 × 96 | Two metres square, seamless |
| runner.png | 128 × 160 | One entire rug, border included |
| door.png | 64 × 160 | Omit the handle. The brass hardware is 3D. |
| plaster.png | 64 × 64 | Tileable ceiling |
| velvet.png | 48 × 48 | Couch and curtain fabric |
| oak.png | 64 × 64 | Furniture and trim |
| pines.png, valley.png, night.png | 96 × 64 | Two framed paintings and the window view |
| hand.png | 100 × 70 | Transparent hand, sleeve and torch. Draw the lens near (18, 26). |
| ghost.png | 128 × 128 | Unmodified transparent frame from the team's Piskel. Used for the encounter and the capture close-up. |
| back.png | 128 × 128 | Optional rear view. Match the original margins and keep the feet at y=123. This bypasses the temporary hair shader. |

Use room_finish.gd for surface mapping and tints. It skips already textured meshes. Modify dressing.gd for trim, lamps and furniture. The MultiMesh batches are visual. Keep collision and route logic in house.gd. Optional bell.tscn, doll.tscn, torch.tscn and cell.tscn replace the corresponding pedestal and prop together. Use a visual Node3D with a centred floor pivot and a total height near one metre. Pickup labels sit at 1.18 m. The original props' interaction coordinates stay fixed. held_light.gd styles the hand overlay. hair.gdshader conceals the face during pursuit when no back.png is present. The capture view uses the supplied front sprite directly. See ASSETS.md for the sourcing list.

## Verification

Use Godot 4.7.2 Compatibility from this project folder. Leave the keyboard and mouse idle during automated runs.

~~~sh
godot --headless --script demo_art/check_finish.gd
godot --headless --script checks.gd
godot --headless --script lighting_checks.gd
godot --audio-driver Dummy --script visual_check.gd
godot --audio-driver Dummy --fixed-fps 60 --script walk.gd
~~~

The visual harness uses scripted positions. It writes 19 PNGs to user://. Frames 20–22 use the same camera through a full blackout. The separate movement test sends input events, takes four more frames (09–12), triggers a room expansion, escapes and restarts. It can capture the store while the screen is dark. Frame 17 shows the lit store.

The lighting pass retains the startup visibility safeguard and the timed blackout. Two spotlights follow one flicker state. Real-time spot shadows remain off because of banding on Intel Arc. Contact shadows are decorative. The floor plan and timed pursuit are unchanged. The reference's chains are omitted so the exit remains immediately usable in light.

## Jam disclosure draft

The team designed the game and supplied the Piskel ghost, visual reference and demo materials. ChatGPT and Codex assisted with GDScript, procedural art and audio, the environment pass, debugging and automated playtesting. Props, sound mix and difficulty remain provisional.
