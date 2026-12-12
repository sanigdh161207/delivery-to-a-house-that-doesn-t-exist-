extends SceneTree


func _initialize():
	call_deferred("verify")


func verify():
	for test in range(4):
		var g = load("res://House.tscn").instantiate()
		root.add_child(g)
		g.set_physics_process(false)
		for k in [".", "C", "T", "B"]:
			g.player.position = g.points[k] + Vector3.RIGHT
			if k == ".": g.player.position = Vector3(5,0,1.6)
			g.cam.look_at(g.points[k]+Vector3(0,1.55 if k=="." else (0.5 if k=="C" else 0.78),0.508 if k=="." else 0.0))
			await physics_frame
			await physics_frame
			g._physics_process(0.01)
			assert(g.target == k)
			g.interact()
		assert(g.stage == 4)
		for i in mini(test, 2):
			g.player.position = g.points[["a", "b"][i]]
			g._physics_process(0.01)
		assert(g.points.E.z == -23 - 8 * mini(test, 2))
		assert(g.path.get_id_path(Vector2i(5, 1), g.tile(g.points.E) + Vector2i(0, -1)).size() > 10)
		g.timer = 0
		g._physics_process(0.01)
		assert(g.dark and g.cycle == 1)
		g.timer = 0
		g._physics_process(0.01)
		assert(!g.dark)
		if test <= 1:
			g.player.position = g.points.E + Vector3.BACK
			g.cam.look_at(g.points.E+Vector3(0,1.62,0.5))
			await physics_frame
			g._physics_process(0.01)
			g.interact()
		elif test == 2:
			g.charge = 0
			g._physics_process(0.01)
			assert(!g.spare)
			g.charge = 0
			g._physics_process(0.01)
		else:
			g.timer = 0
			g.player.position = g.spirit.position
			g._physics_process(0.01)
		assert(g.ended)
		print(g.hint.text)
		g.free()
	quit()
