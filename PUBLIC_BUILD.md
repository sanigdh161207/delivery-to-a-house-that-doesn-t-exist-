# Running the game

Open this directory in Godot 4.7.2, let it finish importing and press F5. The main scene is `layout/BlueprintHouse.tscn`. The earlier escape prototype is still available in `EscapeHall.tscn`.

The public source runs with the bundled Cursed Woman, Drillimpact arms and basic doors. The Windows build uses the local Wretch and Fanix door art. To use those assets or the earlier prototype hands, install the files below from your locally obtained packs. Git excludes these asset paths.

| Pack | File in the pack | Destination |
| --- | --- | --- |
| PSX Doors Free Sample by Fanix Studio | `GLB/PSX_DoorFrame_Wood.glb` | `assets/escape/doors/DoorFrame.glb` |
| PSX Doors Free Sample by Fanix Studio | `GLB/PSX_Door_Wood.glb` | `assets/escape/doors/Door.glb` |
| PSX Doors Free Sample by Fanix Studio | `GLB/PSX_ChainAndPadlock.glb` | `assets/escape/doors/Chain.glb` |
| PSX Doors Free Sample by Fanix Studio | `GLB/PSX_Sign_Exit.glb` | `assets/escape/doors/ExitSign.glb` |
| PSX Doors Free Sample by Fanix Studio | `GLB/PSX_Keypad.glb` | `assets/escape/doors/Keypad.glb` |
| LESED PSX Survivor Hands | `models/LESED_Survivor_Hands.glb` | `assets/escape/hands/SurvivorHands.glb` |
| Privately supplied Wretch model | `wretch_textured.glb` (lit variant) | `assets/ghost/model/wretch_textured.glb` |

The Wretch model is optional and is supplied separately by its owner. The LESED hands are only used by the earlier prototype.

Godot imports the embedded textures. The packs’ notices are in the destination folders. House assets and their licenses are listed in `assets/environment/provenance/CREDITS.md` and `assets/environment/provenance/Asset inventory.csv`.
