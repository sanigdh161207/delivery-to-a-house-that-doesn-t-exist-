extends SceneTree

var game
var rendered := false

func _initialize() -> void:
	call_deferred("run")

func stop(message: String) -> void:
	printerr("FAIL ", message, " at ", game.player.position)
	quit(1)

func move_to(goal: Vector3) -> bool:
	Input.action_press("walk_forward")
	for frame in 260:
		var position: Vector3 = game.player.position
		if Vector2(position.x-goal.x,position.z-goal.z).length() < 0.14 and absf(position.y-goal.y) < 0.25:
			Input.action_release("walk_forward")
			return true
		game.player.look_at(Vector3(goal.x,position.y,goal.z))
		await physics_frame
		if game.ended:
			break
	Input.action_release("walk_forward")
	stop("route blocked approaching %s" % goal)
	return false

func route(waypoints: Array) -> bool:
	for point in waypoints:
		if !await move_to(point):
			return false
	return true

func use_at(point: Vector3, expected: String) -> bool:
	game.cam.look_at(point)
	await physics_frame
	var pressed := InputEventKey.new()
	pressed.physical_keycode = KEY_E
	pressed.pressed = true
	if game.target != expected:
		stop("aim expected %s, focused %s" % [expected,game.target])
		return false
	Input.parse_input_event(pressed)
	Input.flush_buffered_events()
	var released := InputEventKey.new()
	released.physical_keycode = KEY_E
	Input.parse_input_event(released)
	Input.flush_buffered_events()
	game.cam.rotation = Vector3.ZERO
	await physics_frame
	await physics_frame
	return true

func capture(name: String) -> void:
	if !rendered:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://../Screenshots/GhostAndWalls-" + name + ".png")
	if image.save_png(path) != OK:
		stop("screenshot could not be saved")

func load_run() -> void:
	await scene_changed
	game = current_scene
	await physics_frame
	await physics_frame

func deliver(entry_frame: bool) -> bool:
	if !await use_at(Vector3(5,1.55,0.508),"."):
		return false
	if !await route([Vector3(5,0,-0.82)]):
		return false
	if entry_frame:
		game.player.rotation.y = 0.44
		game.cam.rotation.x = -0.06
		await capture("Entry")
	if !await route([Vector3(5,0,-2.10),Vector3(3.50,0,-2.10)]):
		return false
	if !await use_at(Vector3(2,0.48,-2.15),"C"):
		return false
	if game.stage != 2 or !game.world.has_node("FrontDoorInfill") or game.world.has_node("FrontDoorVisual"):
		stop("pizza drop did not replace the entrance")
		return false
	return true

func capture_and_restart() -> bool:
	if !await deliver(true):
		return false
	if rendered:
		for frame in 37:
			await physics_frame
		game.cam.look_at(game.ghost_model.global_position+Vector3.UP*1.03)
		await capture("Manifestation")
		game.cam.rotation = Vector3.ZERO
	if !await route([Vector3(3.50,0,-1.10),Vector3(8,0,-1.10)]):
		return false
	if !await use_at(Vector3(8,0.78,-2),"T"):
		return false
	if !await route([Vector3(7,0,-0.96),Vector3(7,0,-3.92)]):
		return false
	if !await use_at(Vector3(7,0.78,-5),"B"):
		return false
	if !await route([Vector3(5,0,-3.92),Vector3(5,0,-2.91)]):
		return false
	game.cam.look_at(game.spirit.position+Vector3.UP*1.2)
	while !game.dark and !game.ended:
		await physics_frame
	while game.adapted_light.light_energy < 0.254 and !game.ended:
		await physics_frame
	if game.ended or game.ghost_model.active_clip != &"Chase" or !game.ghost_model.is_visible_in_tree():
		stop("3D chase pose did not render before capture")
		return false
	await capture("Pursuit")
	while !game.ended:
		await physics_frame
	if !game.captured or game.ghost_model.visible or game.shade.get_child_count() != 2:
		stop("original capture sequence did not start")
		return false
	for frame in 32:
		await physics_frame
	if !game.hint.visible or !game.hint.text.contains("She found you") or game.shade.get_child_count() != 1:
		stop("capture portrait and restart prompt did not finish")
		return false
	var restart := InputEventKey.new()
	restart.keycode = KEY_R
	restart.pressed = true
	Input.parse_input_event(restart)
	Input.flush_buffered_events()
	await load_run()
	if game.stage != 0 or game.captured or game.ghost_model.visible or !game.disturbed.is_empty():
		stop("restart retained the previous run")
		return false
	print("PASS 3D pursuit, original jumpscare and restart")
	return true

func run() -> void:
	rendered = DisplayServer.get_name() != "headless"
	change_scene_to_file("res://House.tscn")
	await load_run()
	if !await capture_and_restart() or !await deliver(false):
		return
	var spirit_before: Vector3 = game.spirit.position
	# Climb and return along both flights before starting the flashlight timer.
	if !await route([
		Vector3(3.50,0,-1.10),Vector3(1,0,-1.10),Vector3(1,0,-3),
		Vector3(-1,0,-3),Vector3(-7,3,-3),Vector3(-9,3,-3),
		Vector3(-7,3,-3),Vector3(-1,0,-3),Vector3(1,0,-3),Vector3(1,0,-6),Vector3(-1,0,-6),
		Vector3(-7,-3,-6),Vector3(-9,-3,-6),Vector3(-7,-3,-6),Vector3(-1,0,-6),
		Vector3(1,0,-6),Vector3(1,0,-1.10),Vector3(8,0,-1.10),
	]):
		return
	if !await use_at(Vector3(8,0.78,-2),"T"):
		return
	if !await route([Vector3(7,0,-0.96),Vector3(7,0,-3.92)]):
		return
	if !await use_at(Vector3(7,0.78,-5),"B"):
		return
	if !await route([Vector3(8,0,-3.55),Vector3(8,0,-6.0)]):
		return
	game.player.rotation.y = 0.0
	game.cam.rotation = Vector3(-0.08,0,0)
	while !game.dark and !game.ended:
		await physics_frame
	# The first second is nearly black before the nearby trim becomes legible.
	while game.dark and game.adapted_light.light_energy < 0.27 and !game.ended:
		await physics_frame
	if game.ended or game.spirit.position.distance_to(spirit_before) < 0.2:
		stop("blackout pursuit did not advance safely")
		return
	if !await route([Vector3(8,0,-11.8),Vector3(2,0,-12.0),Vector3(2,0,-19.0),
		Vector3(5,0,-19.0),Vector3(5,0,-22.0),Vector3(8,0,-22.0),Vector3(8,0,-24.0),
		Vector3(5,0,-24.2),Vector3(5,0,-26.0),Vector3(4,0,-26.0),Vector3(4,0,-29.3),
		Vector3(5,0,-29.3)]):
		return
	while game.dark and !game.ended:
		await physics_frame
	if !game.disturbed.has("b") or !await use_at(game.points.E+Vector3(0,1.62,0.5),"E"):
		stop("expanded route did not reach the exit")
		return
	if !game.ended or !game.hint.text.contains("OUTSIDE"):
		stop("escape did not finish")
		return
	print("PASS visual reset: delivery, infill, both flights in both directions, pickups, blackout pursuit, expansion and escape")
	quit()
