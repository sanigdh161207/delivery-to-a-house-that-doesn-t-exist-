extends "res://layout/HousePlaythroughCheck.gd"

const Art = preload("res://assets/yellow_seal/SealArt.gd")
const Visual = preload("res://assets/yellow_seal/ArtifactVisual.gd")


func run() -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	game = current_scene
	await frames(4)
	if !check_audio() or !await check_surfaces() or !await check_art():
		return
	print("PASS supplied 3D artifacts, seal and activation effects, surface footsteps and sound routing")
	game.audio_cues.stop()
	game.generator_audio.stop()
	unload_current_scene()
	game = null
	# The dummy mixer stops its voices on wall-clock time even in a fixed-FPS test.
	var drain_until := Time.get_ticks_msec() + 220
	while Time.get_ticks_msec() < drain_until:
		await process_frame
	quit()


func check_audio() -> bool:
	var cues: Node = game.audio_cues
	var hum := cues.electrical_hum as AudioStreamWAV
	var room := cues.house_tone as AudioStreamWAV
	return require(hum != null and room != null and hum.loop_mode == AudioStreamWAV.LOOP_FORWARD
		and room.loop_mode == AudioStreamWAV.LOOP_FORWARD and cues.capture_scream.resource_path.ends_with("Caught.mp3") and cues.apparition_sting.resource_path.ends_with("Apparition.ogg")
		and game.house_power_cut_sample.resource_path.ends_with("house_power_failure.wav"),
		"loop settings or authored scare/outage clips are missing")


func check_surfaces() -> bool:
	for spot in [[Vector3(.04,0,-1.39),"tile"],[Vector3(.68,0,-6.10),"wood_boards"],
			[Vector3(.92,-3.05,-7.87),"concrete"],[Vector3(-.91,.30,-9.72),"wood_stairs"]]:
		place_player(spot[0])
		await frames(1)
		var sample: AudioStream = game.footsteps.next_step(game.player,true)
		var alternate: AudioStream = game.footsteps.next_step(game.player,true)
		var casual: AudioStream = game.footsteps.next_step(game.player,false)
		var other_walk: AudioStream = game.footsteps.next_step(game.player,false)
		if !require(casual != other_walk and casual.resource_path.contains("Courier/courier_"),
				"walking did not use a varied step from the supplied recording"):
			return false
		if !require(sample != alternate and sample.resource_path.contains("foot_"+spot[1]+"_run"),
				"missing surface footstep bank at %s. Got %s" % [spot[0],sample.resource_path]):
			return false
	return true


func check_art() -> bool:
	for item in Art.STRIPS:
		var frames := Art.for_item(item)
		if !require(frames.get_frame_count(&"idle")==1 and frames.get_frame_count(&"touch")==7
				and !frames.get_animation_loop(&"touch"),"bad frames for "+item):
			return false
	var generator: Visual = game.generator_art
	var painting: Visual = game.cellar_painting_art
	if !require(generator.visible and painting.visible and !generator.get_parent().get_node("Model").visible
			and !painting.get_parent().get_node("Model").visible and generator.has_node("ArtifactSeal")
			and generator._materials.size() > 0 and painting._materials.size() > 0,"supplied 3D generator, seal or painting is missing"):
		return false
	game._interact("pizza_table")
	game._interact("torch")
	for item in ["wine","painting","mask"]:
		var key := find_item(item)
		if game._has_container_door(key):
			game._interact(key)
		game._interact("loot:"+key)
		var held_art := game.hands_view.left_item as Visual
		if !require(game.held_item == item and !game.inspection.visible and held_art != null
				and !held_art._materials.is_empty() and held_art._pulse.is_running(),"physical pickup did not equip and animate "+item):
			return false
		if item == "wine":
			if !require(game.hands_view.left_item.has_node("ArtifactSeal"),"missing yellow seal on the wine"):
				return false
			tap(KEY_Q)
			if !require(game.seal_warning.visible and game.held_item == "wine"
					and game.artifacts.player_speed_factor() == 1.0,"peeling the seal immediately drank the wine"):
				return false
			tap(KEY_Q)
			if !require(game.artifacts.is_unsealed(Seals.WINE) and game.held_item.is_empty(),
					"equipped wine was not consumed separately"):
				return false
		if item == "painting":
			place_player(Vector3(.52,.02,-5.84))
			await frames(3)
			if !await use("mount",KEY_Q):
				return false
		if item == "mask":
			game.remaining = 4.45
			game._set_blackout(true)
			tap(KEY_Q)
			if !require(game.seal_warning.visible and !game.sight_active,"peeling the mask seal immediately used it"):
				return false
			tap(KEY_Q)
			if !require(game.artifacts.is_unsealed(Seals.MASK) and game.held_item.is_empty(),
					"equipped Mask was not unsealed separately"):
				return false
			game._set_blackout(false)
	game._set_held("fuse_a")
	if !await visit_generator():
		return false
	game._set_held("fuse_b")
	if !await visit_generator() or !await visit_generator() or !await visit_generator():
		return false
	if !require(generator._pulse.is_running() and game.safe_lamp.visible,"generator activation missed its animation or the ward"):
		return false
	await frames(3)
	return require(!painting.is_visible_in_tree() and game.mounted_art.is_visible_in_tree()
		and game.artifacts.seals_broken==3,
		"painting handoff or seal count changed")
