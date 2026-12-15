extends RefCounted

const STEP = preload("res://layout/Tread.wav")
const Sounds = preload("res://layout/scares/ScareSounds.gd")
const Pacing = preload("res://layout/ScarePacing.gd")
const ENTITY_STEPS: Array[AudioStream] = [
	preload("res://assets/audio/Courier/entity_01.wav"),
	preload("res://assets/audio/Courier/entity_02.wav"),
	preload("res://assets/audio/Courier/entity_03.wav"),
	preload("res://assets/audio/Courier/entity_04.wav"),
	preload("res://assets/audio/Courier/entity_05.wav"),
]

var _entity_step_index := -1

var voices: Array[AudioStreamPlayer3D] = []
var previous_take := {}
var voice_index := 0
var _apparition_cued := false
var _close_cue := Pacing.Cue.NONE
var _crawling := false
var _blackout_peek := false
var path := PackedVector3Array()
var clip := &""
var time := 0.0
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
var duration_left := 0.0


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
	if family in [&"heel",&"soft_sole"]:
		_entity_step_index = (_entity_step_index+randi_range(1,ENTITY_STEPS.size()-1))%ENTITY_STEPS.size()
		previous_take[family] = _entity_step_index
		return ENTITY_STEPS[_entity_step_index]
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
	voice.volume_db = gain_db - (3.0 if family in [&"heel",&"soft_sole"] else 0.0)
	voice.play()

func footsteps_busy() -> bool:
	return trail_active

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

func interrupt(cancel_audio := true):
	trail_active = false
	if cancel_audio:
		for voice in voices:
			voice.stop()

func tick(h,dt: float,allowed: bool):
	if !allowed:
		if is_instance_valid(h.apparition) or footsteps_busy():
			h._clear_haunt_visual()
		return
	if trail_active:
		tick_trail(dt)
	if !is_instance_valid(h.apparition):
		return
	time += dt
	var rig: Node3D = h.apparition
	if clip == &"Peek":
		# Withdraw using the same authored pose samples.
		var at := minf(time,2.90)
		if time > 3.18: at = maxf(0,2.90-(time-3.18)*2.35)
		if _blackout_peek:
			at = 2.9 * smoothstep(.08,.63,time) * (1.0-smoothstep(.90,1.75,time))
		var a := h.spirit.animation_player(rig) as AnimationPlayer
		var pose := &"Peek" if at < 1.55 else &"Approach_Peek"
		if a.assigned_animation != pose:
			a.play(pose)
			a.pause()
		a.seek(at if at < 1.55 else at-1.55,true)
	elif path.size() >= 2:
		var progress := clampf(time/duration_left,0,1)
		rig.position = path[0].lerp(path[1],progress)
	if _close_cue != Pacing.Cue.NONE:
		_tick_close(rig)
	var height := .45 if _crawling else (1.38 if _close_cue != Pacing.Cue.NONE else 1.25)
	var focus := rig.global_position+Vector3.UP*height
	var visible: bool = h._blackout_peek_visible(focus) if _blackout_peek else h._torch_focus(focus)
	visible = visible and !h._inside_safe(rig.position)
	var revealed := time >= (.26 if clip == &"Peek" else .08)
	if visible and revealed and !_apparition_cued:
		_apparition_cued = true
		h._sound_apparition(focus,_blackout_peek)
		if _close_cue != Pacing.Cue.NONE:
			h.mood.distort(.20,.56)
			h.audio_cues.duck_power(.52)
	var fade := minf(1.0,minf(time/.17,h.haunt_visual_left/.19))
	rig.visible = visible and revealed
	for mesh in rig.find_children("*","MeshInstance3D",true,false):
		mesh.transparency = 1.0-fade

func _tick_close(rig: Node3D):
	var progress := clampf(time/duration_left,0,1)
	var rise := smoothstep(0.0,.43,progress)
	var retreat := smoothstep(.60,1.0,progress)
	rig.position = path[0].lerp(path[1],rise).lerp(path[2],retreat)

func start(h,point: Vector3,heading: Vector3,action: StringName,duration: float):
	h.apparition = h.spirit.make_rig(h.art)
	h.apparition.position = point
	_apparition_cued = false
	h.apparition.rotation.y = atan2(heading.x,heading.z)
	h.apparition_near_limit = 2.6 if action == &"Peek" else .78
	duration_left = duration
	h.haunt_visual_left = duration
	time = 0
	clip = action
	_close_cue = Pacing.Cue.NONE
	_crawling = false
	_blackout_peek = false
	var a := h.spirit.animation_player(h.apparition) as AnimationPlayer
	a.play(action)
	a.advance(0)
	if action == &"Peek": a.pause()
	h.apparition.hide()
	for mesh in h.apparition.find_children("*","MeshInstance3D",true,false):
		mesh.transparency = 1
	path.clear()
	return a

func peek(h,during_blackout := false) -> bool:
	var options: Array = h._glimpse_doorways(during_blackout)
	if options.is_empty(): return false
	var point: Vector3 = options.front()
	var best := -INF
	for anchor in options:
		var score: float = -h.camera.global_basis.z.dot(h.camera.global_position.direction_to(h.to_global(anchor+Vector3.UP*1.3)))
		if score > best:
			best = score
			point = anchor
	var normal := Vector3.RIGHT*signf(h.player.position.x-point.x)
	start(h,point,normal,&"Peek",minf(h._dark_time_left(),1.9) if during_blackout else 4.45)
	_blackout_peek = during_blackout
	if during_blackout:
		# A faint edge on the figure keeps the peek readable without lighting the room.
		for mesh in h.apparition.find_children("*","MeshInstance3D",true,false):
			mesh.layers = 4
		var rim := OmniLight3D.new()
		rim.position = Vector3.UP*1.5 + normal*.66
		rim.light_color = Color("a5afbe")
		rim.light_energy = 1.20
		rim.omni_range = 1.65
		rim.light_cull_mask = 4
		h.apparition.add_child(rim)
	return true

func cross_hall(h) -> bool:
	# The opposing ground-floor openings give the crawl an entry and exit off the beam.
	if absf(h.player.position.y) > .24: return false
	var ground: Node3D = h.floor_roots["Ground"]
	for suffix in ["0","1"]:
		var a: Vector3 = h.to_local(ground.get_node("HallLeftHeader"+suffix).global_position)-Vector3.UP*2.35
		var b: Vector3 = h.to_local(ground.get_node("HallRightHeader"+suffix).global_position)-Vector3.UP*2.35
		var dir := a.direction_to(b)
		var mid := (a+b)*.5
		if !h._torch_focus(h.to_global(mid+Vector3.UP*.45)): continue
		if Geometry3D.get_closest_point_to_segment(h.player.position,a,b).distance_to(h.player.position)<1.7: continue
		var margin := .92
		while margin > .38 and !h._clear(a-dir*margin,b+dir*margin):
			margin -= .14
		if margin <= .38: continue
		a -= dir*margin
		b += dir*margin
		if h._inside_safe(a) or h._inside_safe(b): continue
		var action := &"Crawl" if h.spirit.player.has_animation(&"Crawl") else &"Walk"
		var anim := start(h,a,b-a,action,a.distance_to(b)/2.65) as AnimationPlayer
		if action == &"Walk":
			# The bundled fallback rig has no crawl clip. Keep its existing gait low.
			h.apparition.scale *= Vector3(1.0,.38,1.0)
		anim.speed_scale = 1.08
		_crawling = true
		path = PackedVector3Array([a,b])
		return true
	return false

func close_scare(h, cue: Pacing.Cue) -> bool:
	var eye: Vector3 = h.camera.global_position
	var aim: Vector3 = -h.beam.global_basis.z.slide(Vector3.UP).normalized()
	if aim.is_zero_approx(): return false
	var forward := eye+aim*2.3
	var space: PhysicsDirectSpaceState3D = h.get_world_3d().direct_space_state
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(forward+Vector3.DOWN*.95,forward+Vector3.DOWN*1.95,1))
	if floor_hit.is_empty() or floor_hit.normal.y < .70: return false
	var center: Vector3 = h.to_local(floor_hit.position)+Vector3.UP*.035
	if absf(center.y-h.player.position.y) > .27 or h._inside_safe(center): return false
	if !h._torch_focus(h.to_global(center+Vector3.UP*1.38)): return false
	if !h._clear(h.player.position,center): return false
	var side := aim.cross(Vector3.UP)
	var from := center+aim*.47
	var to := center-aim*.38
	var duration := .52
	match cue:
		Pacing.Cue.SWIPE:
			from = center+side*.69
			to = center-side*.69
			duration = .48
		Pacing.Cue.DROP:
			from = center+Vector3.UP*.67
			to = center-Vector3.UP*.54
		Pacing.Cue.RISE:
			from = center-Vector3.UP*.64
			to = from
			duration = .65
	if cue in [Pacing.Cue.FACE,Pacing.Cue.SWIPE] and !h._clear(from,to): return false
	start(h,from,h.player.position-center,&"Lunge",duration)
	_close_cue = cue
	path = PackedVector3Array([from,center,to])
	return true
