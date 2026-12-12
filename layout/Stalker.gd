extends RefCounted

const STEP = preload("res://layout/Tread.wav")
const HIT = preload("res://layout/Impact.wav")
const DRAG = preload("res://layout/Scrape.wav")
var path := PackedVector3Array()
var clip := &""
var time := 0.0
var next_step := 0.0
var rush_left := 0.0
var rush_origin := Vector3.ZERO
var rush_end := Vector3.ZERO
var duration_left := 0.0
var face_lock := 26.0
var pending := &""
var step_index := 0
var sound := AudioStreamPlayer3D.new()

func install(house):
	house.add_child(sound)
	sound.unit_size = 2.8
	sound.max_distance = 13
	sound.max_db = -3
	sound.max_polyphony = 3
	if !house.step_audio.stream:
		house.step_audio.stream = STEP

func beat(point: Vector3, drag := false):
	sound.global_position = point
	var sample := DRAG if drag else STEP
	if sound.stream != sample:
		sound.stream = sample
	sound.pitch_scale = randf_range(.8,1.07)
	sound.volume_db = -6 if drag else -4
	sound.play()

func rush(h):
	var rear: Vector3 = h.camera.global_basis.z.slide(Vector3.UP).normalized()
	rush_end = h.player.global_position + rear*.55 + Vector3.UP*.17
	rush_origin = rush_end + rear*5 + h.camera.global_basis.x*randf_range(-1.4,1.4)
	rush_left = 1.52
	next_step = 0
	step_index = 0
	h.audio_cues.duck_power(1.8)

func interrupt():
	rush_left = 0
	sound.stop()

func tick(h,dt: float,allowed: bool):
	face_lock = maxf(0,face_lock-dt)
	if !allowed:
		interrupt()
		if is_instance_valid(h.apparition) or h.haunting_scare:
			h._clear_haunt_visual()
		return
	next_step -= dt
	if rush_left > 0:
		rush_left = maxf(0,rush_left-dt)
		var f := 1-rush_left/1.52
		if next_step <= 0:
			var point := rush_origin.lerp(rush_end,f)
			point.x += .14 if step_index%2 else -.14
			beat(point)
			sound.volume_db = lerpf(-11,-3,f)
			step_index += 1
			next_step = lerpf(.26,.128,f)
		return
	if !is_instance_valid(h.apparition): return
	time += dt
	if clip == &"Peek":
		# Reverse the same pose samples to withdraw behind the jamb.
		var at := minf(time,2.90)
		if time > 3.18: at = maxf(0,2.90-(time-3.18)*2.35)
		var a := h.apparition.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
		var pose := &"Peek" if at < 1.55 else &"Approach_Peek"
		if a.assigned_animation != pose:
			a.play(pose)
			a.pause()
		a.seek(at if at < 1.55 else at-1.55,true)
	elif path.size() >= 2:
		var f := clampf(time/duration_left,0,1)
		h.apparition.position = path[0].lerp(path[1],f)
		if next_step <= 0:
			beat(h.apparition.global_position,clip == &"Crawl")
			next_step = .21 if clip == &"Chase" else (.52 if clip == &"Crawl" else .64)
	# Dither only at the edges, never materialize an idle figure in the open.
	var alpha := minf(1,minf(time/.17,h.haunt_visual_left/.19))
	for mesh in h.apparition.find_children("*","MeshInstance3D",true,false):
		mesh.transparency = 1-alpha

func start(h,point: Vector3,heading: Vector3,action: StringName,duration: float):
	h.apparition = h.spirit.make_rig(h.art)
	h.apparition.position = point
	h.apparition.rotation.y = atan2(heading.x,heading.z)
	h.apparition_near_limit = 2.6 if action == &"Peek" else .78
	duration_left = duration
	h.haunt_visual_left = duration
	time = 0
	next_step = .13
	clip = action
	var a := h.apparition.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	a.play(action)
	a.advance(0)
	if action == &"Peek": a.pause()
	for mesh in h.apparition.find_children("*","MeshInstance3D",true,false):
		mesh.transparency = 1
	path.clear()
	return a

func peek(h) -> bool:
	var options: Array = h._glimpse_doorways()
	if options.is_empty(): return false
	var point: Vector3 = options.front()
	var best := -INF
	for anchor in options:
		var score: float = -h.camera.global_basis.z.dot(h.camera.global_position.direction_to(h.to_global(anchor+Vector3.UP*1.3)))
		if score > best:
			best = score
			point = anchor
	var normal := Vector3.RIGHT*signf(h.player.position.x-point.x)
	start(h,point,normal,&"Peek",4.45)
	return true

func cross_hall(h,action: StringName) -> bool:
	# Pair the actual opposing door centres and extend into the two rooms.
	if absf(h.player.position.y) > .24: return false
	var ground: Node3D = h.floor_roots["Ground"]
	var pairs := ["0","1"]
	pairs.shuffle()
	for suffix in pairs:
		var a: Vector3 = h.to_local(ground.get_node("HallLeftHeader"+suffix).global_position)-Vector3.UP*2.35
		var b: Vector3 = h.to_local(ground.get_node("HallRightHeader"+suffix).global_position)-Vector3.UP*2.35
		var dir := a.direction_to(b)
		var mid := (a+b)*.5
		var focus: Vector3 = h.to_global(mid+Vector3.UP*(.52 if action == &"Crawl" else 1.07))
		if !h.camera.is_position_in_frustum(focus) or !h._clear(h.player.position,mid): continue
		if Geometry3D.get_closest_point_to_segment(h.player.position,a,b).distance_to(h.player.position)<1.18: continue
		var margin := .92
		while margin > .38 and !h._clear(a-dir*margin,b+dir*margin):
			margin -= .14
		if margin <= .38: continue
		a -= dir*margin
		b += dir*margin
		if h._inside_safe(a) or h._inside_safe(b): continue
		if randf()<.5:
			var tmp := a
			a = b
			b = tmp
		var speed := 4.9 if action == &"Chase" else (1.75 if action == &"Crawl" else 1.42)
		var duration := a.distance_to(b)/speed
		var anim: AnimationPlayer = start(h,a,b-a,action,duration)
		anim.get_animation(action).loop_mode = Animation.LOOP_LINEAR
		anim.speed_scale = speed/(3.65 if action == &"Chase" else (1.55 if action == &"Crawl" else 1.24))
		path = PackedVector3Array([a,b])
		pending = &""
		return true
	return false

func flash(h):
	if face_lock > 0: return
	face_lock = h.face_cooldown
	h._show_face(false)
	h.haunting_scare = true
	h.haunt_visual_left = .36
	h.scare_camera.rotation.z = randf_range(-.085,.085)
	h.scare_camera.fov = 53
	h.scare_camera.create_tween().tween_property(h.scare_camera,"fov",34.0,.21).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	h.audio_cues.nearby(HIT)
	h.mood.distort(.29,.66)

