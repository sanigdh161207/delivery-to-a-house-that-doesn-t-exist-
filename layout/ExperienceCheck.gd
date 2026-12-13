extends "res://layout/HousePlaythroughCheck.gd"

func run() -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	game = current_scene
	await frames(4)
	if !check_audio() or !await check_pause():
		return
	if !await check_cycle() or !await check_painting() or !check_receipts() or !await check_pause_restart():
		return
	print("PASS pause, restart and comfort settings, torch timing, late Mask reveal, painting pressure, sounds and receipts")
	quit()


func check_audio() -> bool:
	var cues: Node = game.audio_cues
	for field in ["electrical_hum","door_creak","torch_flicker","torch_cut","torch_return",
			"container_open","artifact_activation","painting_placement","keypad_click","keypad_rejected",
			"keypad_unlocked","ending_cancelled","ending_completed"]:
		if !require(cues.get(field) is AudioStream,"missing audio for "+field):
			return false
	return require(game.house_power_cut_sample != null and game.torch_failure_sample != null
		and game.generator_audio.stream != null,"missing start, power cut, or first failure cue")


func check_pause() -> bool:
	game._interact("couch")
	await frames(10)
	game._interact("fuse")
	tap(KEY_ESCAPE)
	if !require(!game.inspection.visible and !paused,"Esc should close inspection before opening pause"):
		return false
	var before: float = game.opening.elapsed
	tap(KEY_ESCAPE)
	await frames(6)
	if !require(paused and game.pause_menu.visible and is_equal_approx(before,game.opening.elapsed),
			"pause did not freeze the opening timer"):
		return false

	var menu = game.pause_menu
	menu.look_speed.value = 1.4
	menu.brightness.value = 1.3
	menu.reduced_effects.button_pressed = true
	if !require(is_equal_approx(game.look_speed,1.4) and is_equal_approx(game.brightness,1.3)
			and game.reduced_effects and game.mood.reduced_effects,"settings did not reach the player view"):
		return false
	# The test exercises live controls without replacing the player's saved preferences.
	menu._dirty = false
	tap(KEY_ESCAPE)
	await frames(2)
	return require(!paused and !menu.visible and game.opening.elapsed > before,"Esc did not resume the game")


func check_cycle() -> bool:
	game._interact("torch")
	game.opening.advance(Opening.FAILURE_AT+game.torch_off_seconds,game.torch_off_seconds)
	await frames(1)
	if !require(!game.blackout and game.beam.visible and !game.beam.shadow_enabled
			and !game.quit_on_standalone_capture and is_equal_approx(game.torch_on_seconds,9.5) and is_equal_approx(game.torch_off_seconds,4.5),
			"expected 9.5 s light, 4.5 s blackout, or the corrected torch setup"):
		return false
	place_player(Vector3(-.30,0,-1.35))
	game.remaining = .96
	await frames(5)
	if !require(game.warned_this_cycle and game.torch_status.caption.text.begins_with("Torch fading"),
			"low-charge warning did not fire before blackout"):
		return false
	game.remaining = .016
	await frames(2)
	if !require(game.blackout and !game.beam.visible and game.remaining > 4.4,"the regular blackout duration was wrong"):
		return false

	game.artifacts.unseal(Seals.MASK)
	game.remaining = .40
	tap(KEY_F)
	await frames(2)
	if !require(game.sight_active and game.artifacts.mask_seconds_left > .25
			and !game.artifacts.mask_ready(game.cycle),"Mask rejected a late reveal or can be reused in the same cycle"):
		return false
	game.spare_count = 1
	game.remaining = .014
	await frames(2)
	return require(!game.blackout and !game.sight_active and game.artifacts.mask_ready(game.cycle+1)
		and game.spare_count == 0 and game.remaining > 11.9,
		"light return did not clear the Mask or apply the spare cell")


func check_receipts() -> bool:
	var cancelled: ColorRect = Ending.new()
	var completed: ColorRect = Ending.new()
	game.hud.add_child(cancelled)
	game.hud.add_child(completed)
	cancelled.finish(1,false,true)
	completed.finish(2,true,true)
	return require(cancelled.outcome == Ending.Outcome.CANCELLED and completed.outcome == Ending.Outcome.COMPLETED
		and cancelled.recipient.text != completed.recipient.text and completed.seals.text.begins_with("2 / 3"),
		"delivery receipts did not distinguish the seal outcomes")


func check_painting() -> bool:
	game._set_held("painting")
	game._interact("mount")
	if !require(game.painting_frame.visible and game.artifacts.painting_mounted
			and !game.painting_frame.find_children("*","OmniLight3D",false,false).is_empty(),
			"mounting the painting did not light up the frame"):
		return false
	game.remaining = .01
	await frames(2)
	game.remaining = .01
	await frames(2)
	return require(!game.blackout and game.remaining > 8.15 and game.remaining <= 8.25,
			"the mounted painting did not shorten the next light cycle")


func check_pause_restart() -> bool:
	game.opening_audio.stop()
	game.distant_entity_audio.stop()
	game.haunt_audio.stop()
	game.step_audio.stop()
	game.audio_cues.stop()
	game.stalker.interrupt()
	tap(KEY_ESCAPE)
	if !require(game.pause_menu.visible and paused,"could not open pause for restart"):
		return false
	game.pause_menu._restart()
	await scene_changed
	game = current_scene
	await frames(4)
	return require(!paused and !game.pause_menu.visible and !game.delivered and game.hearts == 3,
			"restarting from pause kept old run state")
