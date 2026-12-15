extends SceneTree

var h

func _initialize():
	call_deferred("run")

func shot(label: String):
	if !"--shots" in OS.get_cmdline_user_args():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../.scare-focus-pass/"+label+".png"))

func look_at_point(point: Vector3):
	h.camera.look_at(point)
	h.beam.rotation = Vector3.ZERO

func run():
	change_scene_to_file("res://layout/BlueprintHouse.tscn")
	await scene_changed
	h = current_scene
	await physics_frame
	h.set_physics_process(false)
	h._interact("pizza_table")
	h._interact("torch")
	h.player.position = Vector3(1,.02,-4.95)
	look_at_point(Vector3(-1.59,1.27,-7.91))
	await physics_frame
	var cue = h.ScarePacing.Cue
	var focused := Vector3(-1.59,1.27,-7.91)
	assert(h._torch_focus(focused))
	assert(!h._torch_focus(h.beam.global_position + -h.beam.global_basis.z*3.5+h.beam.global_basis.x*1.55))
	assert(!h._torch_focus(h.beam.global_position + -h.beam.global_basis.z*7.7))
	assert(h._try_scare(cue.PEEK))
	assert(!h.audio_cues._apparition.playing)
	assert(!h.apparition.visible)
	h.stalker.tick(h,1.52,true)
	assert(h.apparition.visible and h.stalker._apparition_cued and h.audio_cues._apparition.stream == h.audio_cues.apparition_sting)
	h.stalker.tick(h,1.35,true)
	await shot("doorway-peek")
	look_at_point(Vector3(4,1.4,-5))
	h.stalker.tick(h,.02,true)
	assert(!h.apparition.visible)
	h._clear_haunt_visual()
	assert(!h._try_scare(cue.PEEK))
	for door in ["bedroom_door","bathroom_door"]:
		h._toggle_door(door)
	for frame in 28:
		await process_frame
	h.player.position = Vector3(0,.02,-5)
	look_at_point(Vector3(0,.55,-8.6))
	await physics_frame
	assert(h._try_scare(cue.CRAWL))
	assert(h.stalker._crawling)
	h.stalker.tick(h,h.haunt_visual_left*.5,true)
	assert(h.apparition.visible)
	await shot("hallway-crawl")
	h._set_blackout(true)
	assert(!is_instance_valid(h.apparition) and !h._torch_focus(focused))
	h._set_blackout(false)
	h.hearts = 2
	assert(!h._try_scare(cue.CRAWL) and !h._try_scare(cue.FACE))
	h.hearts = 1
	h._refresh_hearts()
	look_at_point(Vector3(0,1.40,-8.4))
	for variant in h.ScarePacing.LAST_HEART:
		assert(h._try_scare(variant))
		h.stalker.tick(h,h.haunt_visual_left*.47,true)
		assert(h.apparition.visible and h.stalker._apparition_cued and !h.capture_started and h.hearts == 1)
		if variant == cue.FACE:
			await shot("last-heart-face")
		h._clear_haunt_visual()
	assert(!h._try_scare(cue.PEEK))
	look_at_point(Vector3(8,1.4,-5))
	await physics_frame
	assert(!h._try_scare(cue.FACE))
	h.hearts = 3
	h.player.position = Vector3(1,.02,-4.95)
	look_at_point(focused)
	await physics_frame
	h.scare_pacing.remaining = 0.0
	h.behaviour._cue_left = 100.0
	for frame in 30:
		h._tick_horror(1.0/60)
	assert(is_instance_valid(h.apparition) and h.scare_pacing.remaining >= 27.5)
	h.keypad_open = true
	h._tick_horror(.016)
	assert(!is_instance_valid(h.apparition))
	print("PASS real torch cone, furniture and wall occlusion, peek, crawl, four last-heart scares, and blackout or keypad interruption")
	h.stalker.interrupt()
	h.audio_cues.stop()
	h.queue_free()
	# The dummy mixer drains on wall time even in fixed-FPS runs.
	var drain_until := Time.get_ticks_msec() + 250
	while Time.get_ticks_msec() < drain_until:
		await process_frame
	quit()
