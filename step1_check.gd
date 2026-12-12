extends SceneTree

var g
func _initialize():
	call_deferred("run")

func event(code,press,repeat=false):
	var e = InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = press
	e.echo = repeat
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func aim(position,point):
	g.player.position = position
	g.cam.look_at(point)
	await physics_frame
	await physics_frame

func run():
	change_scene_to_file("res://House.tscn")
	await scene_changed
	g = current_scene
	await physics_frame
	await physics_frame
	await aim(Vector3(5,0,-1.15),Vector3(5,1.55,0.508))
	assert(g.target == "")
	event(KEY_E,true)
	event(KEY_E,false)
	assert(g.stage==0)
	await aim(Vector3(5,0,3.1),Vector3(5,1.55,0.508))
	assert(g.target=="")
	await aim(Vector3(5,0,1.6),Vector3(5,1.55,0.508))
	assert(g.target=="." and g.focus.meshes["."][0].material_overlay==g.focus.white)
	event(KEY_E,true)
	event(KEY_E,true,true)
	event(KEY_E,false)
	assert(g.stage==1)
	await aim(Vector3(3.5,0,-2.1),Vector3(2,0.48,-2.15))
	assert(g.target=="C")
	event(KEY_E,true)
	event(KEY_E,true,true)
	event(KEY_E,false)
	assert(g.stage==2 and g.animator.animation==&"appear")
	await aim(Vector3(8,0,-0.96),Vector3(8,0.78,-2))
	assert(g.target=="T")
	event(KEY_E,true)
	event(KEY_E,false)
	await aim(Vector3(7,0,-3.92),Vector3(7,0.78,-5))
	assert(g.target=="B")
	event(KEY_E,true)
	event(KEY_E,false)
	await aim(Vector3(3,0,-7.86),Vector3(3,0.9,-9))
	assert(g.target=="a" and g.focus.meshes.a[0].material_overlay==g.focus.blue)
	event(KEY_E,true)
	event(KEY_E,false)
	assert(g.disturbed==["a"])
	event(KEY_R,true)
	event(KEY_R,false)
	await scene_changed
	g=current_scene
	await physics_frame
	await physics_frame
	event(KEY_E,true)
	event(KEY_E,false)
	g.player.position=Vector3(5,0,-2)
	event(KEY_W,true)
	await physics_frame
	assert(is_equal_approx(g.player.velocity.length(),3.0))
	event(KEY_SHIFT,true)
	await physics_frame
	assert(is_equal_approx(g.player.velocity.length(),4.5))
	var bob = false
	for i in 239:
		bob = bob or absf(g.cam.position.y-1.55)>0.001
		await physics_frame
	assert(bob and g.exhausted and is_zero_approx(g.stamina) and g.sprint_bar.value==0)
	for i in 90:
		await physics_frame
	assert(g.exhausted and is_equal_approx(g.stamina,0.25))
	await physics_frame
	assert(!g.exhausted and g.stamina>0.25)
	g.player.position=Vector3(5,0,-2)
	await physics_frame
	assert(is_equal_approx(g.player.velocity.length(),4.5))
	event(KEY_W,false)
	event(KEY_SHIFT,false)
	g.stamina=0
	for i in 360:
		await physics_frame
	assert(is_equal_approx(g.stamina,1.0))
	print("PASS House: wall, range, letter, couch, pickups, artifact, outlines, movement speeds, bob, 4s exhaustion, >25% restart and 6s refill")
	quit()
