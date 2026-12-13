extends "res://layout/HousePlaythroughCheck.gd"

const Art = preload("res://assets/yellow_seal/SealArt.gd")


func run() -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	game = current_scene
	await frames(4)
	if !check_audio() or !await check_surfaces() or !await check_art():
		return
	print("PASS five pixel-art clips, confirmed touch animations, 2D generator and painting, surface footsteps and sound routing")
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
		and room.loop_mode == AudioStreamWAV.LOOP_FORWARD and cues.capture_scream.resource_path.ends_with("entity_scream_near.wav")
		and game.house_power_cut_sample.resource_path.ends_with("house_power_failure.wav"),
		"loop settings or authored scare/outage clips are missing")


func check_surfaces() -> bool:
	for spot in [[Vector3(.04,0,-1.39),"tile"],[Vector3(.68,0,-6.10),"wood_boards"],
			[Vector3(.92,-3.05,-7.87),"concrete"],[Vector3(-.91,.30,-9.72),"wood_stairs"]]:
		place_player(spot[0])
		await frames(1)
		var sample: AudioStream = game.footsteps.next_step(game.player,false)
		var alternate: AudioStream = game.footsteps.next_step(game.player,false)
		if !require(sample != alternate and sample.resource_path.contains("foot_"+spot[1]+"_walk"),
				"missing surface footstep bank at %s. Got %s" % [spot[0],sample.resource_path]):
			return false
	return true


func check_art() -> bool:
	for item in Art.STRIPS:
		var frames := Art.for_item(item)
		if !require(frames.get_frame_count(&"idle")==1 and frames.get_frame_count(&"touch")==7
				and !frames.get_animation_loop(&"touch"),"bad frames for "+item):
			return false
	var generator: AnimatedSprite3D = game.generator_art
	var painting: AnimatedSprite3D = game.attic_art
	if !require(generator.visible and painting.visible and !generator.get_parent().get_node("Model").visible
			and !painting.get_parent().get_node("Model").visible,"an artifact still uses the 3D mesh"):
		return false
	for item in ["mask","wine","painting"]:
		var key := find_item(item)
		game._interact(key)
		var display = game.inspection.artifact_art
		if !require(display.visible and display.item_id==item and display.sprite.animation==&"idle",
				"opening inspection did not show "+item):
			return false
		game._inspect_contents()
		if !require(display.sprite.is_playing() and display.sprite.animation==&"touch"
				and display.seal.visible==(item!="painting"),"confirmed touch did not animate "+item):
			return false
		game.inspection.close()
	game._set_held("fuse_a")
	game._interact("generator")
	var carried: String = "painting" if !painting.get_parent().visible else ""
	game._set_held("fuse_b")
	game._interact("generator")
	game._set_held(carried)
	if !require(generator.is_playing() and game.safe_lamp.visible,"generator activation missed its animation or the ward"):
		return false
	game._interact("mount")
	await frames(3)
	return require(!painting.is_visible_in_tree() and game.mounted_art.is_visible_in_tree()
		and game.mounted_art.is_playing() and game.artifacts.seals_broken==3,
		"painting handoff or seal count changed")
