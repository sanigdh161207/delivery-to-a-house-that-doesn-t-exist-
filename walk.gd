extends SceneTree
var g

func _initialize():
	call_deferred("run")

func key(code, down):
	var e = InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code):
	key(code,true)
	key(code,false)

func walk(code, axis, goal):
	var direction = sign(goal-g.player.position[axis])
	key(code,true)
	for frame in 220:
		await physics_frame
		if direction*(goal-g.player.position[axis]) <= 0.025:
			key(code,false)
			return
	key(code,false)
	print("BLOCKED ",goal," ",g.player.position," ",g.hint.text)
	quit(1)
	await process_frame

func use_at(point):
	var before = g.cam.rotation
	g.cam.look_at(point)
	tap(KEY_E)
	g.cam.rotation = before

func snap(label):
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("user://" + label + ".png")

func run():
	change_scene_to_file("res://House.tscn")
	await scene_changed
	g = current_scene
	await physics_frame
	await physics_frame
	tap(KEY_ESCAPE)
	assert(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE)
	var click = InputEventMouseButton.new()
	click.pressed = true
	g._input(click)
	tap(KEY_F3)
	assert(g.inspection)
	tap(KEY_F3)
	tap(KEY_E)
	await walk(KEY_W,2,-2)
	snap("09_inside")
	var look = InputEventMouseMotion.new()
	look.relative = Vector2(-500,40)
	g._input(look)
	assert(DisplayServer.get_name() == "headless" or g.player.rotation.y > 1.4)
	look.relative *= -1
	g._input(look)
	await walk(KEY_A,0,3.2)
	use_at(Vector3(2,0.48,-2.15))
	assert(g.stage == 2 and g.path.is_point_solid(Vector2i(5,0)))
	await walk(KEY_D,0,7.3)
	use_at(Vector3(8,0.78,-2))
	await walk(KEY_D,0,8)
	await walk(KEY_W,2,-5)
	use_at(Vector3(7,0.78,-5))
	assert(g.stage == 4)
	var start = g.spirit.position
	await walk(KEY_W,2,-8)
	assert(g.spirit.position == start)
	await walk(KEY_S,2,-7.8)
	await walk(KEY_W,2,-12)
	snap("10_dining")
	await walk(KEY_A,0,2)
	assert(g.disturbed == ["b"])
	await walk(KEY_W,2,-17)
	assert(g.dark and g.hud.text == "" and start != g.spirit.position)
	await walk(KEY_W,2,-19)
	await walk(KEY_D,0,5)
	snap("11_store")
	await walk(KEY_W,2,-22)
	await walk(KEY_D,0,8)
	await walk(KEY_W,2,-24)
	await walk(KEY_A,0,5)
	await walk(KEY_W,2,-26)
	await walk(KEY_A,0,4)
	await walk(KEY_W,2,-29.9)
	await walk(KEY_D,0,5)
	while g.dark and !g.ended:
		await physics_frame
	snap("12_exit")
	use_at(g.points.E+Vector3(0,1.62,0.5))
	print(g.hint.text," cycles=",g.cycle)
	assert(g.ended and g.hint.text.contains("OUTSIDE"))
	tap(KEY_R)
	await scene_changed
	assert(current_scene.stage == 0 and current_scene.disturbed.is_empty())
	await create_timer(0.4).timeout
	print("PASS walk, growth, escape, restart")
	quit()
