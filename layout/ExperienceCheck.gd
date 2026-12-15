extends "res://layout/HousePlaythroughCheck.gd"

const ArtifactRules = preload("res://layout/ArtifactRun.gd")

func run() -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	game = current_scene
	await frames(4)
	if !check_audio() or !await check_pause():
		return
	if !await check_cycle() or !await check_viewmodel() or !await check_movement() or !await check_inventory_capacity() or !await check_battery_inventory() or !await check_painting() or !check_receipts() or !check_seals() or !check_scare_pacing() or !await check_pause_restart():
		return
	print("PASS pause, restart and comfort settings, torch timing, three-second Mask reveal and reversed movement, painting pressure, walk and sprint speeds, hand motion, inventory, sounds and receipts")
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
	game._interact("pizza_table")
	await frames(10)
	game._interact("exit_inscription")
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

	game._set_held("mask")
	game.remaining = .40
	tap(KEY_Q)
	if !require(!game.sight_active and game.held_item == "mask"
			and game.artifacts.is_unsealed(Seals.MASK) and game.seal_warning.visible and game.artifacts.control_direction() == 1.0,"late Mask use consumed the reveal or inverted normal blackout controls"):
		return false
	game.remaining = 4.45
	tap(KEY_Q)
	if !require(game.sight_active and game.artifacts.mask_seconds_left == 3.0
			and game.artifacts.seals_broken == 1 and game.held_item.is_empty() and !game.artifacts.mask_ready(game.cycle),"Mask did not grant the full three-second reveal"):
		return false
	place_player(Vector3(.20,0,-5.45))
	var before: Vector3 = game.player.position
	Input.action_press("walk_forward")
	await frames(5)
	Input.action_release("walk_forward")
	if !require(game.player.position.z > before.z,"forward movement was not reversed during the reveal"):
		return false
	if DisplayServer.get_name() != "headless":
		var mouse := InputEventMouseMotion.new()
		mouse.relative = Vector2(16,12)
		game._input(mouse)
		if !require(game.player.rotation.y > 0.0 and game.camera.rotation.x > 0.0,
				"horizontal and vertical look were not reversed during the reveal"):
			return false
	while game.artifacts.mask_seconds_left > 0.0:
		await physics_frame
	if !require(game.blackout and !game.sight_active and game.artifacts.control_direction() == 1.0,
			"Mask highlight or control reversal persisted after three seconds"):
		return false
	place_player(Vector3(.20,0,-5.45))
	before = game.player.position
	Input.action_press("walk_forward")
	await frames(5)
	Input.action_release("walk_forward")
	if !require(game.player.position.z < before.z,"forward movement did not recover while the blackout continued"):
		return false
	game._set_held("battery")
	game.remaining = .014
	await frames(2)
	if !require(!game.blackout and !game.sight_active and game.artifacts.mask_ready(game.cycle+1)
			and game.held_item == "battery","light return did not clear the Mask or preserve the equipped spare cell"):
		return false
	tap(KEY_F)
	return require(game.held_item.is_empty() and game.remaining > 11.9,"using the cell did not extend the light")


func check_viewmodel() -> bool:
	game._apply_settings(game.look_speed,game.brightness,false)
	place_player(Vector3(.35,.02,-5.8))
	game._set_held("basement_key")
	await frames(3)
	if !require(game.inventory._labels[game.equipped_slot].text.contains("Cellar Key") and game.inventory._labels.size() == 2
			and game.hands_view.model.scene_file_path.ends_with("drillimpact/Arms.glb") and game.hands_view.left_item != null
			and game.camera.to_local(game.hands_view.right_grip.global_position).x > 0.0
			and game.camera.to_local(game.hands_view.left_grip.global_position).x < 0.0,
			"handed viewmodel and inventory slots disagree"):
		return false
	var grip: Node3D = game.hands_view.right_grip
	var wrist := grip.get_parent() as BoneAttachment3D
	var lens_forward: Vector3 = grip.global_basis.x.normalized()
	if !require(wrist != null and wrist.bone_name == &"hand.R"
			and game.camera.is_position_in_frustum(grip.global_position)
			and lens_forward.dot(-game.camera.global_basis.z) > .85,
			"torch is detached from the right hand, outside the view, or aimed away"):
		return false
	Input.action_press("walk_forward")
	await frames(19)
	Input.action_release("walk_forward")
	if !require(game.player_view.hand_offset.length() > .003 and game.player_view.motion_blur.length() > .15
			and game.mood.warp.visible,"movement did not drive hand bob or blur"):
		return false
	await frames(80)
	game._set_held("")
	return require(game.player_view.hand_offset.length() < .012 and game.player_view.motion_blur.length() < .03,
			"hand bob or motion blur remained after stopping")


func check_movement() -> bool:
	place_player(Vector3(.35,.02,-4.96))
	await frames(3)
	var prior_foot: bool = game._alternate_step
	Input.action_press("walk_forward")
	await frames(3)
	if !require(game.stride_velocity.length() < .7,"walking started at full speed"):
		Input.action_release("walk_forward")
		return false
	await frames(4)
	if !require(game._alternate_step != prior_foot,"first footstep missed the first seven movement frames"):
		Input.action_release("walk_forward")
		return false
	await frames(21)
	var speed: float = game.player.velocity.slide(Vector3.UP).length()
	if !require(absf(speed-2.18) < .06,"walk did not settle at the intended pace"):
		Input.action_release("walk_forward")
		return false
	Input.action_press("sprint")
	await frames(25)
	var running: float = game.player.velocity.slide(Vector3.UP).length()
	if !require(absf(running-3.45) < .06 and game.camera.fov > 77.4,"sprint pace or camera transition did not settle"):
		Input.action_release("walk_forward")
		Input.action_release("sprint")
		return false
	Input.action_release("walk_forward")
	Input.action_release("sprint")
	await frames(25)
	return require(game.stride_velocity.is_zero_approx() and absf(game.camera.fov-77.0) < .2,
			"the player or camera drifted after stopping")


func check_inventory_capacity() -> bool:
	place_player(Vector3(.33,.02,-5.24))
	game.remaining = 300.0
	await frames(2)
	game._pick_up("wine")
	game._pick_up("battery")
	if !require(game.item_slots == ["wine","battery"] and game.held_item == "battery"
			and game.dropped_items.is_empty(),"both inventory slots did not fill"):
		return false
	tap(KEY_1)
	if !require(game._pick_up("mask") and game.item_slots == ["mask","battery"] and game.dropped_items.size() == 1,
			"an over-capacity pickup did not replace just the selected slot"):
		return false
	var drop: String = game.dropped_items.keys()[0]
	if !require(game.dropped_items[drop].item == "wine","wrong item dropped from a full inventory"):
		return false
	tap(KEY_2)
	if !require(game.held_item == "battery","slot 2 did not equip the spare cell"):
		return false
	game._set_held("")
	await frames(2)
	if !await use(drop) or !require(game.item_slots == ["mask","wine"] and game.dropped_items.is_empty(),
			"dropped wine could not be recovered by aiming and pressing E"):
		return false

	# Pick up a real cabinet item with both slots occupied, then swap back via its dropped target.
	tap(KEY_1)
	game._set_held("painting")
	place_player(game.nav.get_point_position(26))
	await frames(3)
	if !await take_world_item("store_boxes"):
		return false
	if !require(game.item_slots == ["fuse_a","wine"] and game.dropped_items.size() == 1,
			"cabinet pickup did not preserve the replaced item"):
		return false
	drop = game.dropped_items.keys()[0]
	var original_area: Area3D = game.targets[drop]
	if !require(game.dropped_items[drop].item == "painting" and original_area.collision_layer == 2,
			"dropped painting is missing its pickup target"):
		return false
	if !await use(drop):
		return false
	if !require(game.item_slots == ["painting","wine"] and game.dropped_items.size() == 1
			and !game.dropped_items.has(drop) and original_area.collision_layer == 0,
			"a full-inventory swap duplicated or consumed a dropped item"):
		return false
	tap(KEY_2)
	game._set_held("")
	drop = game.dropped_items.keys()[0]
	await frames(2)
	if !await use(drop) or !require(game.item_slots == ["painting","fuse_a"] and game.dropped_items.is_empty(),
			"the item from the second swap was lost"):
		return false

	game._set_held("")
	tap(KEY_1)
	game._set_held("")
	print("PASS full inventory, cabinet replacement, drop targeting, and repeated E swaps")
	return true


func check_receipts() -> bool:
	var cancelled: ColorRect = Ending.new()
	var completed: ColorRect = Ending.new()
	game.hud.add_child(cancelled)
	game.hud.add_child(completed)
	cancelled.finish(1,false,true)
	completed.finish(2,true,true)
	var correct: bool = cancelled.outcome == Ending.Outcome.CANCELLED and completed.outcome == Ending.Outcome.COMPLETED
	correct = correct and cancelled.epilogue.text.contains("remains sealed") and completed.epilogue.text.contains("beside you")
	correct = correct and cancelled.recipient.text != completed.recipient.text and completed.seals.text.begins_with("2 / 3")
	cancelled.queue_free()
	completed.queue_free()
	return require(correct,"delivery receipts did not show the King's fate")


func check_battery_inventory() -> bool:
	game._set_held("wine")
	game.item_slots[1] = "battery"
	game._select_slot(0)
	game.remaining = 4.0
	game._recharge_torch()
	if !require(game.item_slots == ["wine",""] and game.held_item == "wine"
			and is_equal_approx(game.remaining,6.5),
			"F did not consume a battery from the other inventory slot without changing the equipped item"):
		return false
	game.item_slots[1] = "battery"
	game._set_blackout(true)
	game._recharge_torch()
	if !require(game.item_slots[1] == "battery","recharging during blackout consumed a battery"):
		return false
	game._set_blackout(false)
	game.has_torch = false
	game._recharge_torch()
	if !require(game.item_slots[1] == "battery","recharging without the torch consumed a battery"):
		return false
	game.has_torch = true
	game.item_slots[1] = ""
	game._set_held("")
	print("PASS F recharge consumes one battery from either slot, adds 2.5 seconds, and preserves it when unavailable")
	return true



func check_painting() -> bool:
	game._set_held("painting")
	var before: float = game.behaviour.aggression
	place_player(Vector3(.52,.02,-5.84))
	await frames(3)
	if !await use("mount",KEY_Q):
		return false
	if !require(game.painting_frame.visible and game.artifacts.painting_mounted
			and game.behaviour.aggression > before and game.haunts._active
			and !game.painting_frame.find_children("*","OmniLight3D",false,false).is_empty(),
			"mounting the painting did not light up the frame"):
		return false
	game.remaining = .01
	await frames(2)
	game.remaining = .01
	await frames(2)
	return require(!game.blackout and game.remaining > 9.46 and game.remaining <= 9.5,
			"mounting the painting incorrectly shortened the next light cycle")


func check_seals() -> bool:
	for usage in 8:
		var run := ArtifactRules.new()
		var expected := 0
		for seal in [Seals.GENERATOR,Seals.MASK,Seals.WINE]:
			if usage & (1 << seal):
				expected += 1
				if !require(run.unseal(seal) and !run.unseal(seal),"a seal could be broken more than once"):
					return false
		if !require(run.carry_painting() and run.mount_painting() and run.seals_broken == expected,
				"the painting contributed a seal"):
			return false
		var receipt: ColorRect = Ending.new()
		game.hud.add_child(receipt)
		# Score the opened seals while the Generator, Mask and Wine are still unused.
		receipt.finish(run.seals_broken,run.painting_mounted,true)
		var expected_ending := Ending.Outcome.COMPLETED if expected >= 2 else Ending.Outcome.CANCELLED
		if !require(receipt.outcome == expected_ending,"wrong ending for seal combination %d" % usage):
			return false
		receipt.queue_free()
		var wine := run.is_unsealed(Seals.WINE)
		if wine and !require(run.player_speed_factor() == 1.0 and run.drink_wine() and !run.drink_wine(),
				"the wine did not require a separate drink action"):
			return false
		if !require(run.seals_broken == expected and run.player_speed_factor() == (1.25 if wine else 1.0)
				and run.ghost_speed_bonus() == (.5 if wine else 0.0),"drinking the wine changed the seal count or the speed modifiers"):
			return false
	print("PASS all eight seal combinations before activation, plus Painting and Wine usage")
	return true


func check_scare_pacing() -> bool:
	var pacing_type := preload("res://layout/ScarePacing.gd")
	var cue = pacing_type.Cue
	var pacing = pacing_type.new()
	var aim := Vector3.FORWARD
	var quiet := preload("res://layout/PaintingHaunts.gd").new()
	if !require(!quiet.tick(90.0,1),"painting audio played before it was mounted"):
		return false
	quiet.start()
	if !require(quiet.tick(5.0,3),"mounted painting did not schedule extra sound"):
		return false
	for tick in 60:
		if !require(pacing.advance(1.0,2,true,true,aim,true) == cue.NONE
				and pacing.advance(1.0,3,false,true,aim,true) == cue.NONE,
				"scheduled a scare at two hearts or without the torch"):
			return false
	if !require(is_equal_approx(pacing.remaining,pacing_type.OPENING_DELAY),"blackout or two hearts spent the visual scare budget"):
		return false
	pacing.advance(12.1,3,true,true,aim,false)
	pacing.advance(.2,3,true,true,aim,false)
	if !require(pacing.advance(.11,3,true,true,aim,false) == cue.PEEK,"steady focus did not arm the opening peek"):
		return false
	if !require(pacing.advance(.2,3,true,true,Vector3.LEFT,false) == cue.NONE and pacing.remaining == 0.0,
			"a failed placement spent the cue or a camera whip counted as steady focus"):
		return false
	pacing.presented(cue.PEEK)
	if !require(pacing.remaining == 28.0,"full health cooldown changed"):
		return false
	pacing.advance(22.01,3,true,true,aim,true)
	if !require(pacing.advance(.31,3,true,true,aim,true) == cue.CRAWL,"painting did not shorten the delay to the crawl"):
		return false
	pacing.remaining = 0.0
	pacing.after_hit()
	if !require(pacing.remaining >= 8.0,"no quiet period after contact"):
		return false
	pacing = pacing_type.new()
	for expected in pacing_type.LAST_HEART:
		pacing.advance(pacing.remaining+.01,1,true,false,aim,false)
		pacing.advance(.01,1,true,true,aim,false)
		if !require(pacing.advance(.31,1,true,true,aim,false) == expected,"last-heart variants did not cycle"):
			return false
		pacing.presented(expected)
		if !require(pacing.remaining == 36.0,"last-heart cooldown changed"):
			return false
	print("PASS focused scare pacing, two-heart silence, painting pressure, and all last-heart variants")
	return true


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
