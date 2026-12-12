extends SceneTree

var g
var failed = false


func _initialize():
	call_deferred("verify")


func capture(label, black = false):
	for frame in 3:
		await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	var save_path = "user://" + label + ".png"
	if img.save_png(save_path) != OK:
		failed = true
	if black:
		var blank = img.get_pixel(0,0)
		if (img.get_pixel(320,180) != blank or img.get_pixel(450,270) != blank):
			failed = true
			printerr("Unexpected detail in blackout")
	var avg = 0.0
	var n = 0
	for x in range(0, img.get_width(), 6):
		for y in range(int(img.get_height() * 0.24), int(img.get_height() * 0.75), 6):
			avg += img.get_pixel(x, y).get_luminance()
			n += 1
	avg /= n
	print(
		label, " mean=", snapped(avg, 0.001), " saved ", ProjectSettings.globalize_path(save_path)
	)
	if (black and avg > 0.035) or (!black and avg < 0.04):
		failed = true
		print("CHECK FAILED ", label)


func view(label, x, z, yaw, pitch):
	g.player.position = Vector3(x,0,z)
	g.player.rotation.y = yaw
	g.cam.rotation.x = pitch
	g._physics_process(0)
	await capture(label)

func verify():
	if DisplayServer.get_name() == "headless":
		print("Run without --headless for visual checks")
		quit(2)
		return
	g = load("res://House.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process_input(false)
	g._physics_process(0)
	await capture("01_note")
	g.player.position = Vector3(5, 0, 1.4)
	g._physics_process(0)
	g.interact()
	g._physics_process(0)
	await capture("02_entry")
	await view("13_parlour", 6.45,-1.12,0.65,-0.3)
	await view("14_rug", 5,-0.24,0,-0.59)
	g.player.position = Vector3(4.4, 0, -1.1)
	g.player.rotation.y = 1.15
	g.cam.rotation.x = -0.25
	g._physics_process(0)
	await capture("03_couch")
	g.player.position = Vector3(3, 0, -2)
	g.cam.look_at(Vector3(2,0.48,-2.15))
	g._physics_process(0)
	g.interact()
	g.player.rotation.y = -PI / 2
	g.cam.rotation = Vector3(-0.1,0,0)
	g._physics_process(0)
	await capture("04_search")
	await view("23_incident", 3.61,-1.53,1.15,-0.64)
	for k in ["T", "B"]:
		g.player.position = g.points[k] + Vector3.RIGHT
		if k == ".": g.player.position = Vector3(5,0,1.6)
		g.cam.look_at(g.points[k]+Vector3(0,1.55 if k=="." else (0.5 if k=="C" else 0.78),0.508 if k=="." else 0.0))
		await physics_frame
		await physics_frame
		g._physics_process(0)
		g.interact()
	g.player.position = Vector3(5, 0, -1.25)
	g.cam.rotation.x = -0.1
	g.player.rotation.y = 0
	g._physics_process(0)
	await capture("05_torch")
	g.timer = 0
	g._physics_process(0.01)
	await capture("06_blackout", true)
	for i in 90:
		g._physics_process(1.0 / 60)
	g.timer = 0
	g._physics_process(0.01)
	await capture("07_return")
	# Position fixtures only. The pursuit, timers and lighting use live gameplay code.
	g.spirit.position = Vector3(8,0,-5)
	await view("15_dining", 8,-8.28,0.78,-0.19)
	await view("16_threshold", 8,-6.22,0,-0.1)
	g.player.position = g.points["a"]
	g._physics_process(0)
	await view("17_store", 2,-16.05,-0.82,-0.14)
	g.hold = 0
	await view("18_kitchen", 8,-24.17,0.69,-0.2)
	await view("19_door", 4,-27.35,-0.26,-0.13)
	g.cycle = 0
	g.spirit.position = Vector3(5.75,0,-0.78)
	await view("20_light", 4.65,-6.2,-PI+0.52,-0.208)
	g.timer = 0
	g._physics_process(0.01)
	await capture("21_black",true)
	while g.dark and !g.ended:
		g._physics_process(1.0/60.0)
	assert(!g.ended)
	print("Spirit after full dark interval ",g.spirit.position)
	await capture("22_back")
	g.player.position = g.spirit.position
	g.timer = 0
	g._physics_process(0.01)
	assert(g.captured)
	await capture("08_capture")
	# Give active audio streams time to finish even under --fixed-fps.
	g.sounds.stop()
	g.steps.stop()
	await create_timer(0.4).timeout
	g.free()
	await process_frame
	quit(int(failed))
