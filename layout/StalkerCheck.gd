extends SceneTree

var h
func _initialize():
	call_deferred("run")

func shot(label: String):
	if !"--shots" in OS.get_cmdline_user_args(): return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/"+label+".png")

func run():
	change_scene_to_file("res://layout/BlueprintHouse.tscn")
	await scene_changed
	h = current_scene
	await physics_frame
	h.set_physics_process(false)
	h.delivered = true
	h.has_torch = true
	h._update_light()
	h.player.position = Vector3(1,.02,-4.95)
	h.camera.look_at(Vector3(-1.59,1.27,-7.91))
	await physics_frame
	print(h.spirit.player.get_animation_list())
	var skeletal: bool = h.spirit.player.has_animation(&"Crawl")
	if skeletal:
		assert(h.spirit.rig.find_children("*","Skeleton3D",true,false)[0].get_bone_count()>=15)
	else:
		assert(h.spirit.player == h.spirit.rig.get_node("AnimationPlayer"))
	assert(h.stalker.peek(h))
	print("peek ",h.apparition.position,h._glimpse_doorways())
	for t in [0.32,1.52,2.88,4.35]:
		h.stalker.tick(h,t-h.stalker.time,true)
		h.haunt_visual_left = 4.45-t
		await process_frame
		assert(h.spirit.animation_player(h.apparition).assigned_animation in [&"Peek",&"Approach_Peek"])
		await shot("peek"+str(t))
	h._clear_haunt_visual()
	h.player.position = Vector3(0,.02,-5)
	h.camera.look_at(Vector3(0,.94,-8.6))
	await physics_frame
	for action in [&"Walk",&"Chase",&"Crawl"]:
		if action == &"Crawl" and !skeletal: continue
		assert(h.stalker.cross_hall(h,action))
		var duration: float = h.haunt_visual_left
		h.stalker.tick(h,duration*.5,true)
		var anim: AnimationPlayer = h.spirit.animation_player(h.apparition)
		anim.seek(.28,true)
		print(action,h.apparition.position,h.stalker.path)
		await shot(String(action))
		h._clear_haunt_visual()
	var seen := {}
	for attempt in 18:
		h.stalker.start_trail(h)
		seen[h.stalker.trail_style] = true
		for frame in 210: h.stalker.tick(h,1.0/60,true)
		assert(!h.stalker.footsteps_busy())
		assert(h.stalker.trail_foot == h.stalker.TRAIL_TIMES[h.stalker.trail_style].size())
		if seen.size() == 3: break
	assert(seen.size() == 3)
	h.stalker.start_trail(h)
	h.stalker.tick(h,.7,true)
	h.stalker.tick(h,.01,false)
	assert(!h.stalker.footsteps_busy())
	print("PASS approaching, crossing and hesitant footfalls plus cancellation")
	h.stalker.rush(h)
	for i in 100: h.stalker.tick(h,.016,true)
	assert(h.stalker.step_index>=7 and !is_instance_valid(h.apparition))
	h.player.position = Vector3(1,.02,-4.95)
	h.camera.look_at(Vector3(-1.59,1.27,-7.91))
	await physics_frame
	assert(h.stalker.snap(h) and h.haunt_visual_left < .6)
	h._clear_haunt_visual()
	for cue in [h.GhostBehaviour.Cue.SWIPE,h.GhostBehaviour.Cue.DROP,h.GhostBehaviour.Cue.RISE]:
		h.stalker.burst_lock = 0
		h._present_ghost_cue(cue)
		assert(h.haunting_scare and h.scare_view.transparent_bg and h.haunt_visual_left < .5)
		assert(h.stalker.impact_family != &"")
		h.stalker.tick(h,.24,true)
		assert(h.stalker.impact_family == &"")
		h._clear_haunt_visual()
		assert(!h.capture_started)
	h.stalker.burst_lock = 0
	h._present_ghost_cue(h.GhostBehaviour.Cue.DROP)
	h.stalker.tick(h,.01,false)
	assert(!h.haunting_scare and h.stalker.impact_family == &"")
	for family in h.stalker.Sounds.BANK:
		h.stalker.play_at(family,h.camera.global_position,-12)
		var previous: int = h.stalker.previous_take[family]
		h.stalker.play_at(family,h.camera.global_position,-12)
		assert(previous != h.stalker.previous_take[family])
	print("PASS four rapid scares, delayed impact, cancellation and all sound families")
	h.stalker.face_lock = 0
	h.stalker.flash(h)
	assert(!h.capture_started and h.haunting_scare)
	await shot("face")
	for i in 16: await process_frame
	await shot("face2")
	h._set_blackout(true)
	assert(!h.haunting_scare and !is_instance_valid(h.apparition))
	print("PASS doorway, supported crossings, phantom steps and interrupted face scare using ", "the skeletal rig" if skeletal else "the scene animation player")
	h.stalker.interrupt()
	h.step_audio.stop()
	h.queue_free()
	for frame in 8: await process_frame
	quit()
