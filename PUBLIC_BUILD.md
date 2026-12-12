# Running the game

Open this directory in Godot 4.7.2, let it finish importing and press F5. The main scene is `layout/BlueprintHouse.tscn`. The earlier escape prototype is still available in `EscapeHall.tscn`.

Install these assets from your locally obtained packs before opening the project. These directories are ignored by Git.

| Pack | File in the pack | Destination |
| --- | --- | --- |
| PSX Doors Free Sample by Fanix Studio | `GLB/PSX_DoorFrame_Wood.glb` | `assets/escape/doors/DoorFrame.glb` |
| PSX Doors Free Sample by Fanix Studio | `GLB/PSX_Door_Wood.glb` | `assets/escape/doors/Door.glb` |
| PSX Doors Free Sample by Fanix Studio | `GLB/PSX_ChainAndPadlock.glb` | `assets/escape/doors/Chain.glb` |
| PSX Doors Free Sample by Fanix Studio | `GLB/PSX_Sign_Exit.glb` | `assets/escape/doors/ExitSign.glb` |
| PSX Doors Free Sample by Fanix Studio | `GLB/PSX_Keypad.glb` | `assets/escape/doors/Keypad.glb` |
| LESED PSX Survivor Hands | `models/LESED_Survivor_Hands.glb` | `assets/escape/hands/SurvivorHands.glb` |
| Privately supplied Wretch model | `wretch_textured.glb` (lit variant) | `assets/ghost/model/wretch_textured.glb` |

To use the animated Wretch, install NumPy for Python and run the following from the repository root, using the path to your own lit model. Godot imports the resulting rig on startup.

```sh
python tools/build_wretch.py "path/to/wretch_textured_v2.glb" assets/ghost/model/wretch_textured.glb
```

The same command accepts the unlit source with a separate output filename. The public checkout uses its bundled Cursed Woman rig when the private model is absent.

Godot imports the embedded textures. The packs’ notices are in the destination folders. House assets and their licenses are listed in `assets/environment/provenance/CREDITS.md` and `assets/environment/provenance/Asset inventory.csv`.
