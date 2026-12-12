extends SceneTree


func _initialize():
	call_deferred("verify")


func verify():
	var g = load("res://House.tscn").instantiate()
	g.hide()
	root.add_child(g)
	assert(g.visible and g.world.is_visible_in_tree())
	g.set_physics_process(false)
	await physics_frame
	await physics_frame
	assert(root.get_camera_3d() == g.cam)
	assert(g.cam.get_world_3d().environment == g.env)
	assert(g.env.ambient_light_sky_contribution == 0)
	assert(!g.shade.visible and g.porch.visible and g.ceiling.visible)
	g.player.position = Vector3(5, 0, 1.4)
	g._physics_process(0)
	assert(g.target == ".")
	g.interact()
	g._physics_process(0)
	await physics_frame
	await physics_frame
	var origin = g.cam.global_position
	var through_door = PhysicsRayQueryParameters3D.create(origin, Vector3(5, 1.55, -5))
	through_door.exclude = [g.player.get_rid()]
	assert(g.cam.get_world_3d().direct_space_state.intersect_ray(through_door).is_empty())
	assert(!g.shade.visible and g.ceiling.visible and g.stage == 1)
	g.inspect_lighting(true)
	assert(
		g.world.get_child(0).material_override.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	)
	g.inspect_lighting(false)
	assert(
		g.world.get_child(0).material_override.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL
	)
	for k in ["C", "T", "B"]:
		g.player.position = g.points[k] + Vector3.RIGHT
		if k == ".": g.player.position = Vector3(5,0,1.6)
		g.cam.look_at(g.points[k]+Vector3(0,1.55 if k=="." else (0.5 if k=="C" else 0.78),0.508 if k=="." else 0.0))
		await physics_frame
		await physics_frame
		g._physics_process(0)
		g.interact()
		g._physics_process(0)
		assert(!g.shade.visible)
		assert(g.emergency.visible == (g.stage < 4))
	assert(g.beam.visible and !g.ceiling.visible and !g.porch.visible)
	g.timer = 0.36
	g._physics_process(0)
	assert(!g.beam.visible and !g.dark)
	g.timer = 0
	g._physics_process(0.01)
	assert(g.shade.visible and !g.beam.visible)
	g.timer = 0
	g._physics_process(0.01)
	assert(!g.shade.visible and g.beam.visible)
	var first = g.spirit.position
	g.timer = 0
	g._physics_process(0.01)
	assert(g.cycle == 2 and g.timer > 2.55)
	assert(g.spirit.position.distance_to(first) > 0.016)
	g.target = "E"
	var event = InputEventKey.new()
	event.keycode = KEY_E
	event.pressed = true
	g._input(event)
	assert(!g.ended)
	print("PASS: camera, doorway ray, fill lights, F3, torch and blackout states")
	quit()
