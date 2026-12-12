LESED - PSX SURVIVOR HANDS 
First-person horror arms with no weapons, for survival horror where you can't fight back.
lesed.itch.io

WHAT'S INSIDE
- models/LESED_Survivor_Hands.glb   rigged arms + props + camera + lights, 22 animations (Godot, Blender, any glTF engine)
- source/LESED_Survivor_Hands.fbx   same rig for Unity / Unreal / others, one take per clip
- source/LESED_Survivor_Hands.blend Blender source with every clip as an NLA track
- textures/                         256x256 PSX textures: survivor, bloody, pale
- godot/survivor_hands.gd           SurvivorHands node: left / right / full-body clip players, lights, skins
- demo/survivor_hands_demo.tscn     dark corridor demo, mouse look + WASD, number keys play the clips
- tests/test_survivor_hands.gd      automated check (godot --headless --script ...)

SPECS
- ~2500 triangles for both arms (anatomical hands), ~600 for props. One 256 px texture for the arms, nearest filtering
- Every frame of every clip is checked: no finger, thumb or palm goes through a prop, the other hand or itself
- 1 armature (FP_Arms): root > camera > upper arm / forearm / hand / 15 finger bones per side + prop bones
- 24 fps. Camera3D sits on the "camera" bone, so shake, flinch and the death fall come with the clips
- Props live on their own bones and are shown/hidden by bone scale (scale 0 = hidden)

CLIPS (arm: L = left only, R = right only, B = both arms + camera)
  L_idle_empty         L   49f  loop  left hand relaxed in view, breathing sway (loop)
  L_hidden             L    3f  loop  left hand lowered out of view (loop)
  lighter_ignite       L   57f        raise a Zippo, flick the lid, strike, flame
  lighter_idle         L   49f  loop  lit lighter held up, flame flicker (loop)
  lighter_close        L   31f        snap the lid shut, lower
  flashlight_draw      L   23f        raise a flashlight
  flashlight_idle      L   49f  loop  aim the flashlight (loop)
  flashlight_shake     L   37f        bang the dying flashlight, it flickers back
  flashlight_putaway   L   21f        switch off and lower
  R_idle_empty         R   49f  loop  right hand relaxed in view (loop)
  R_hidden             R    3f  loop  right hand lowered out of view (loop)
  door_push            R   49f        push a door open with an open palm
  pickup_inspect       R  101f        pick up a key from the floor, turn it over, pocket it
  phone_raise          R   25f        raise an old phone (lit screen)
  phone_idle           R   49f  loop  hold the phone, thumb taps (loop)
  phone_putaway        R   21f        lower the phone
  read_note            B  111f        both hands hold a note up to read
  hide_cover_mouth     B   97f        crouch, cover your mouth, trembling breath
  jumpscare_flinch     B   41f        arms snap up to shield the face
  grabbed_struggle     B   49f  loop  both arms push against something grabbing you, shaking (loop)
  wounded_look         B   85f        stare at a shaking, hurt hand
  death_fall           B   65f        arms flail, camera falls to the floor

GODOT 4 (tested in 4.3)
1. Copy the LESED_Survivor_Hands folder into the root of your project (res://LESED_Survivor_Hands).
2. Add a SurvivorHands node as a child of your player's head (where the eyes are). It brings its own camera.
3. Call:
     $Head/SurvivorHands.left("lighter_ignite")   # lighter: ignite -> idle loop on its own
     $Head/SurvivorHands.right("door_push")
     $Head/SurvivorHands.full("read_note")        # both hands + camera, then left/right resume
     $Head/SurvivorHands.set_skin("bloody")
   Left and right arms play on separate AnimationPlayers, so you can hold the lighter and push a door at the same time.
   One-shots chain into loops (lighter_ignite -> lighter_idle, phone_raise -> phone_idle, ...). Signal clip_finished(clip).
   The flame, flashlight and phone lights switch on by themselves while the prop is visible.
   A dim short-range fill light (hand_fill_energy, 0 = off) keeps the hands readable in dark rooms.

UNITY / UNREAL / OTHER
Import the FBX (scale 1, 24 fps). Each clip is a take. Left-hand clips only key left-arm bones + left props
(lighter, flashlight), right-hand clips only right-arm bones + right props (phone, key, note): use an avatar mask /
layered blend per arm to combine them. Parent your camera to the "camera" bone, or use FP_Camera from the file.

LICENSE
Use in commercial and non-commercial games and videos, modify freely. Do not resell or redistribute the files
themselves as an asset pack. Credit is welcome but not required: "Hands by LESED".

HOW IT WAS MADE
Rigged, textured and animated with code written with an AI coding assistant (Blender Python), directed and checked
by me. The hand shape is built from the MakeHuman base mesh (CC0 public domain), decimated to PSX density.
No image generators, no scanned models.

More horror assets: https://itch.io/s/216077/lesed-horror-dev-bundle-48-packs
