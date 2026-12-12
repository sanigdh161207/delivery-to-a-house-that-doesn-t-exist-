extends SceneTree

func _initialize():
	call_deferred("capture")

func capture():
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	change_scene_to_file("res://House.tscn")
	await scene_changed
	var game = current_scene
	game.target = "."
	game.interact()
	game.player.position = Vector3(5,0,-0.85)
	game.player.rotation.y = 0.48
	game.cam.rotation.x = -0.09
	for i in 20:
		await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	var destination = ProjectSettings.globalize_path("res://Step2-Entry.png")
	var result = image.save_png(destination)
	print("ENTRY FRAME ",destination," result=",result)
	quit(0 if result == OK else 1)
