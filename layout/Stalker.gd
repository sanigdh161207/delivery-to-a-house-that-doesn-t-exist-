extends RefCounted

const STEP = preload("res://layout/Tread.wav")
const Sounds = preload("res://layout/scares/ScareSounds.gd")
const Behaviour = preload("res://layout/GhostBehaviour.gd")
var voices: Array[AudioStreamPlayer3D] = []
var previous_take := {}
var voice_index := 0
var burst_lock := 5.0
var snap_active := false
var impact_family: StringName
var impact_delay := 0.0
var impact_position := Vector3.ZERO
var impact_gain := -7.0
var path := PackedVector3Array()
var clip := &""
var time := 0.0
var next_step := 0.0
var rush_left := 0.0
enum Trail { APPROACH, PASS, HESITATE }
const TRAIL_TIMES := [
	[0,.72,1.39,1.97,2.45,2.83,3.12],
	[0,.41,.77,1.09,1.39,1.73,2.13],
	[0,.64,1.18,2.66,3.08],
]
var trail_style := -1
var trail_active := false
var trail_elapsed := 0.0
var trail_foot := 0
var trail_start := Vector3.ZERO
var trail_end := Vector3.ZERO
var trail_right := Vector3.RIGHT
var rush_origin := Vector3.ZERO
var rush_end := Vector3.ZERO
var duration_left := 0.0
var face_lock := 26.0
var pending := &""
var step_index := 0


func install(house):
	for index in 4:
		var voice := AudioStreamPlayer3D.new()
		house.add_child(voice)
		voice.unit_size = 2.4
		voice.max_distance = 16
		voice.max_db = -4
		voices.append(voice)
	if !house.step_audio.stream:
		house.step_audio.stream = STEP

func next_take(family: StringName) -> AudioStream:
	var takes: Array = Sounds.BANK[family]
	var take := (int(previous_take.get(family,-1)) + randi_range(1,takes.size()-1)) % takes.size()
	previous_take[family] = take
	return takes[take]

func play_at(family: StringName, point: Vector3, gain_db: float):
	var voice := voices[voice_index]
	voice_index = (voice_index+1) % voices.size()
	voice.global_position = point
	voice.stream = next_take(family)
	voice.pitch_scale = randf_range(.93,1.08)
	voice.volume_db = gain_db
	voice.play()

func footsteps_busy() -> bool:
	return trail_active or rush_left > 0

func start_trail(h):
	trail_style = (trail_style+randi_range(1,2)) % TRAIL_TIMES.size() if trail_style >= 0 else randi_range(0,2)
	trail_active = true
	trail_elapsed = 0
	trail_foot = 0
	var floor_at: Vector3 = h.player.global_position + Vector3.UP*.12
	var rear: Vector3 = h.camera.global_basis.z.slide(Vector3.UP).normalized()
	trail_right = rear.cross(Vector3.DOWN)
	var side := -1.0 if randf() < .5 else 1.0
	trail_start = floor_at + rear*5.4 + trail_right*side*1.2
	trail_end = floor_at + rear*1.25 + trail_right*side*.45
	if trail_style == Trail.PASS:
		trail_start = floor_at + rear*2.8 + trail_right*side*2.6
		trail_end = floor_at + rear*.85 - trail_right*side*2.6

func tick_trail(dt: float):
	trail_elapsed += dt
	var times: Array = TRAIL_TIMES[trail_style]
	while trail_foot < times.size() and trail_elapsed >= times[trail_foot]:
		var progress := float(trail_foot)/(times.size()-1)
		var point := trail_start.lerp(trail_end,progress)
		point += trail_right*(.12 if trail_foot%2 else -.12)
		var family := &"soft_sole" if progress < .35 else &"heel"
		if trail_style == Trail.HESITATE and trail_foot == 2: family = &"sole_drag"
		if trail_style == Trail.APPROACH and trail_foot == times.size()-1: family = &"landing"
		play_at(family,point,lerpf(-10,-5,progress))
		trail_foot += 1
	if trail_foot == times.size(): trail_active = false

func rush(h):
	var rear: Vector3 = h.camera.global_basis.z.slide(Vector3.UP).normalized()
	rush_end = h.player.global_position + rear*.55 + Vector3.UP*.17
	rush_origin = rush_end + rear*5 + h.camera.global_basis.x*randf_range(-1.4,1.4)
	rush_left = 1.52
	next_step = 0
	step_index = 0
	h.audio_cues.duck_power(1.8)

func interrupt(cancel_audio := true):
	rush_left = 0
	trail_active = false
	impact_family = &""
	snap_active = false
	if cancel_audio:
		for voice in voices:
			voice.stop()

func tick(h,dt: float,allowed: bool):
	face_lock = maxf(0,face_lock-dt)
	burst_lock = maxf(0,burst_lock-dt)
	if !allowed:
		interrupt()
		if is_instance_valid(h.apparition) or h.haunting_scare:
			h._clear_haunt_visual()
		return
	if impact_family != &"":
		impact_delay -= dt
		if impact_delay <= 0:
			play_at(impact_family,impact_position,impact_gain)
			impact_family = &""
	if trail_active:
		tick_trail(dt)
		return
	next_step -= dt
	if rush_left > 0:
		rush_left = maxf(0,rush_left-dt)
		var f := 1-rush_left/1.52
		if next_step <= 0:
			var point := rush_origin.lerp(rush_end,f)
			point.x += .14 if step_index%2 else -.14
			play_at(&"heel" if step_index%2 else &"soft_sole",point,lerpf(-11,-4,f))
			if rush_left <= .16: play_at(&"breath",rush_end,-9)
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
		if snap_active:
			# Dart out in 0.13 s, hold eye contact, then duck back behind the jamb.
			at = 2.55 * smoothstep(.03,.16,time) * (1.0-smoothstep(.32,.51,time))
		var pose := &"Peek" if at < 1.55 else &"Approach_Peek"
		if a.assigned_animation != pose:
			a.play(pose)
			a.pause()
		a.seek(at if at < 1.55 else at-1.55,true)
	elif path.size() >= 2:
		var f := clampf(time/duration_left,0,1)
		h.apparition.position = path[0].lerp(path[1],f)
		if next_step <= 0:
			play_at(&"claw" if clip == &"Crawl" else &"heel",h.apparition.global_position,-6)
			next_step = .22 if clip == &"Chase" else (.30 if clip == &"Crawl" else .64)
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
	snap_active = false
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
		var speed := 7.4 if action == &"Chase" else (3.15 if action == &"Crawl" else 1.85)
		var duration := a.distance_to(b)/speed
		var anim: AnimationPlayer = start(h,a,b-a,action,duration)
		anim.get_animation(action).loop_mode = Animation.LOOP_LINEAR
		anim.speed_scale = speed/(5.4 if action == &"Chase" else (2.45 if action == &"Crawl" else 1.24))
		path = PackedVector3Array([a,b])
		pending = &""
		return true
	return false

func flash(h):
	if face_lock > 0: return
	face_lock = h.face_cooldown
	burst_lock = 8.0
	h._show_face(false)
	h.haunting_scare = true
	h.haunt_visual_left = .36
	h.scare_camera.rotation.z = randf_range(-.085,.085)
	h.scare_camera.fov = 53
	h.scare_camera.create_tween().tween_property(h.scare_camera,"fov",34.0,.21).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	h.audio_cues.nearby(next_take(&"landing"))
	play_at(&"snarl",h.camera.global_position-h.camera.global_basis.z,-7)
	h.mood.distort(.29,.66)


func snap(h) -> bool:
	if !peek(h): return false
	snap_active = true
	h.haunt_visual_left = .54
	play_at(&"fracture",h.apparition.global_position+Vector3.UP*1.4,-5)
	return true

func queue_impact(family: StringName, point: Vector3, delay: float, gain: float):
	impact_family = family
	impact_position = point
	impact_delay = delay
	impact_gain = gain

func burst(h, cue: Behaviour.Cue):
	if burst_lock > 0: return
	h._show_face()
	h.haunting_scare = true
	h.scare_view.transparent_bg = true
	var display: TextureRect = h.scare_display
	var view: Camera3D = h.scare_camera
	var camera: Camera3D = h.camera
	var center := camera.global_position-camera.global_basis.z*.9
	var side := -1.0 if randf() < .5 else 1.0
	var tween := display.create_tween()
	burst_lock = randf_range(6.0,9.0)
	h.audio_cues.duck_power(.7)
	match cue:
		Behaviour.Cue.SWIPE:
			h.haunt_visual_left = .33
			h.scare_camera.rotation.z = side*.23
			view.h_offset = -side*1.25
			tween.tween_property(view,"h_offset",side*.12,.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_property(view,"h_offset",side*1.25,.16)
			play_at(&"flyby",center+camera.global_basis.x*side,-4)
			queue_impact(&"claw",center-camera.global_basis.x*side*.5,.17,-6)
		Behaviour.Cue.DROP:
			h.haunt_visual_left = .46
			h.scare_camera.rotation.z = PI+side*.10
			view.v_offset = -.95
			tween.tween_property(view,"v_offset",-.035,.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_interval(.12)
			tween.tween_property(view,"v_offset",-.95,.20)
			play_at(&"ceiling",center+Vector3.UP*1.4,-4)
			queue_impact(&"landing",center,.14,-6)
		Behaviour.Cue.RISE:
			h.haunt_visual_left = .40
			h.scare_camera.fov = 72
			view.h_offset = -side*.10
			view.v_offset = .98
			tween.tween_property(view,"v_offset",0.0,.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			h.scare_camera.create_tween().tween_property(h.scare_camera,"fov",32.0,.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			play_at(&"scuttle",center-Vector3.UP*1.1,-5)
			queue_impact(&"slam",center,.22,-8)
