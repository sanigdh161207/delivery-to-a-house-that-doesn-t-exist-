extends SceneTree


# Run in the project with godot --headless --script res://demo_art/check_finish.gd
func _initialize():
	call_deferred("verify")


func verify():
	var g = load("res://House.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	if not "room_finish" in g or not "world" in g:
		printerr("Install the room_finish hook in house.gd before testing.")
		quit(1)
		return
	for i in 3:
		if i > 0:
			g.disturbed.append(["a", "b"][i - 1])
			g.build()
		var count = 0
		var runners = 0
		for m in g.world.get_children():
			if m.has_meta("lo_finish"):
				count += 1
				if m.material_override.albedo_texture == null:
					printerr("Missing texture")
					quit(1)
					return
				if m.material_override.albedo_texture == g.room_finish.textures.get("runner"):
					runners += 1
		print("Extra rooms: ", i, "  textured meshes: ", count, "  rugs: ", runners)
		if count < 40 or runners != 3 + i or !g.room_finish.textures.has_all(["wall","panel","floor","plaster","runner","oak","velvet"]):
			printerr("Check the material colours and mesh layout against the base 0.2 project.")
			quit(1)
			return
		g.room_finish.restore(g.world)
		if g.room_finish.apply_to(g.world) != count:
			printerr("Restore/apply mismatch")
			quit(1)
			return
		await process_frame
	print("PASS: room surfaces, both expansions, restore and reapply")
	quit()
