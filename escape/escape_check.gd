extends SceneTree

var game
var rendered := false

func _initialize() -> void:
	call_deferred("run")

func _require(ok: bool, message: String) -> bool:
	if !ok:
		printerr("FAIL ",message," player=",game.player.position," ghost=",game.spirit.position,
			" cycle=",game.cycle," dark=",game.blackout," remaining=",game.remaining," target=",game._aim())
		quit(1)
	return ok

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func move(goal: Vector3) -> bool:
	Input.action_press("walk_forward")
	for frame in 240:
		var from: Vector3 = game.player.position
		if from.distance_to(goal) < 0.09 or game.escaped:
			Input.action_release("walk_forward")
			return true
		if game.capture_started:
			break
		game.player.look_at(goal)
		await physics_frame
	Input.action_release("walk_forward")
	return _require(false,"could not reach %s" % goal)

func path(points: Array) -> bool:
	for point in points:
		if !await move(point):
			return false
	return true

func shot(label: String) -> void:
	if rendered:
		await RenderingServer.frame_post_draw
		var file := ProjectSettings.globalize_path("res://../Screenshots/EscapePrototype-"+label+".png")
		root.get_texture().get_image().save_png(file)

func wait_for(dark: bool) -> bool:
	for frame in 625:
		if game.blackout == dark:
			return true
		if game.capture_started:
			break
		await physics_frame
	return _require(false,"torch did not reach expected phase")

func aim(point: Vector3, expected: String) -> bool:
	game.camera.look_at(point)
	await physics_frame
	return _require(game._aim() == expected,"aim expected " + expected)

func cut(index: int, finish: bool) -> bool:
	var target := Vector3(0,1.22+index*0.35,game.EXIT_Z+0.166)
	if !await aim(target,"chain%d" % index):
		return false
	var count: int = game.broken
	key(KEY_E,true)
	for frame in 400:
		if game.blackout or game.capture_started or game.broken > count:
			break
		await physics_frame
	key(KEY_E,false)
	game.camera.rotation = Vector3.ZERO
	return _require(game.broken == count+(1 if finish else 0) and !game.capture_started,"unexpected chain result")

func run() -> void:
	rendered = DisplayServer.get_name() != "headless"
	change_scene_to_file("res://EscapeHall.tscn")
	await scene_changed
	game = current_scene
	await physics_frame
	await physics_frame
	var skeleton := game.spirit.rig.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	if !_require(skeleton.get_bone_count() == 16 and game.spirit.player.has_animation(&"Lunge"),
		"face revision skeleton or clip missing"):
		return
	await shot("Entry")
	if !await move(Vector3(0,0,-2.91)) or !await wait_for(true):
		return
	if !_require(game.spirit.position.distance_to(game.last_seen) < 0.06,"chase jumped on light out"):
		return
	game.player.look_at(game.spirit.position)
	Input.action_press("walk_forward")
	for frame in 105:
		if game.capture_started:
			break
		await physics_frame
	Input.action_release("walk_forward")
	if !_require(game.capture_started and game.spirit.position.distance_to(game.player.position) <= 0.52,"capture without physical contact"):
		return
	for frame in 12:
		await physics_frame
	await shot("Capture")
	for frame in 72:
		if game.ended:
			break
		await physics_frame
	if !_require(game.ended and game.curtain.visible and game.hint.text == "R   Restart","black editor end state missing"):
		return
	key(KEY_R,true)
	key(KEY_R,false)
	await scene_changed
	game = current_scene
	await physics_frame
	await physics_frame
	if !_require(!game.capture_started and !game.holding_cutters and game.broken == 0,"restart retained old state"):
		return

	if !await path([Vector3(0,0,-2.04),Vector3(-3.23,0,-2.04),Vector3(-3.23,0,-3.62)]):
		return
	if !await aim(game.CUTTER_POINT+Vector3.UP*0.06,"cutters"):
		return
	await shot("Cutters")
	key(KEY_E,true)
	key(KEY_E,false)
	game.camera.rotation = Vector3.ZERO
	if !_require(game.holding_cutters,"pickup did not equip cutters"):
		return
	if !await path([Vector3(-3.23,0,-2.04),Vector3(0,0,-2.04),Vector3(0,0,-1.4)]) or !await wait_for(true):
		return
	var origin: Vector3 = game.spirit.position
	for frame in 34:
		await physics_frame
	await shot("Blackout")
	if !await path([Vector3(2.40,0,-1.4),Vector3(2.40,0,-5.78),Vector3(0,0,-5.78)]) or !await wait_for(false):
		return
	if !_require(!game.capture_started and game.spirit.position.distance_to(origin)>1.0 and game.spirit.position.distance_to(game.last_light_stop)<0.04,
		"right passage dodge or light return failed"):
		return
	var away: Vector3 = game.spirit.position-game.player.position
	away.y = 0.0
	if !_require(game.spirit.rig.global_basis.z.normalized().dot(away.normalized()) > 0.85,
		"ghost did not turn away before the torch returned"):
		return
	print("PASS physical capture, actual model scare, restart, pickup and right passage dodge")
	if !await move(Vector3(0,0,-5.78)):
		return
	for index in [0,1]:
		if !await cut(index,true):
			return
	if !await cut(2,false):
		return
	if !_require(game.blackout and game.broken == 2 and !game.hint.visible,"blackout interruption lost chain progress"):
		return
	Input.action_press("sprint")
	var ok := await path([Vector3(0,0,-5.58),Vector3(-2.62,0,-5.58),Vector3(-2.62,0,-2.04),
		Vector3(0,0,-2.04),Vector3(0,0,-1.4),Vector3(2.40,0,-1.4),Vector3(2.40,0,-4.9)])
	Input.action_release("sprint")
	if !ok or !await wait_for(false) or !await path([Vector3(2.40,0,-5.78),Vector3(0,0,-5.78)]) or !await cut(2,true):
		return
	if !await aim(Vector3(0,1.51,game.EXIT_Z+0.06),"door"):
		return
	key(KEY_E,true)
	key(KEY_E,false)
	game.camera.rotation = Vector3.ZERO
	for frame in 28:
		await physics_frame
	if !await move(Vector3(0,0,-8.45)):
		return
	if !_require(game.escaped and game.cycle >= 2 and game.broken == 3,"outside did not end the run"):
		return
	await shot("Outside")
	print("PASS all chains across %d blackouts, interrupted cut retained progress, unchained door opened and player stepped outside" % game.cycle)
	quit()
