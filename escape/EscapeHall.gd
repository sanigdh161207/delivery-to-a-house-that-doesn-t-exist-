extends Node3D

@export_range(1.0, 30.0) var torch_on_seconds := 6.0
@export_range(1.0, 20.0) var torch_off_seconds := 4.0
@export_range(0.25, 5.0) var seconds_per_chain := 2.15
@export_range(0.0, 1.0) var blackout_opacity := 0.82
@export var quit_on_standalone_capture := true
@export var footstep_sample: AudioStream
@export var chain_snap_sample: AudioStream
@export var chain_drop_sample: AudioStream

@onready var DOOR: PackedScene = optional_prop("res://assets/escape/doors/Door.glb")
@onready var FRAME: PackedScene = optional_prop("res://assets/escape/doors/DoorFrame.glb")
@onready var CHAIN: PackedScene = optional_prop("res://assets/escape/doors/Chain.glb")
@onready var EXIT_SIGN: PackedScene = optional_prop("res://assets/escape/doors/ExitSign.glb")
const CUTTERS = preload("res://assets/escape/Cutters.tscn")
@onready var HANDS: PackedScene = optional_prop("res://assets/escape/hands/SurvivorHands.glb")
const WALL = preload("res://assets/escape/kitchen/psx_house_wall_solid_01.fbx")
const FLOOR = preload("res://assets/escape/kitchen/psx_house_floor_tiles_01.fbx")
const CEILING = preload("res://assets/escape/kitchen/psx_house_ceiling_01.fbx")
const CABINET = preload("res://assets/escape/kitchen/psx_prop_base_cabinet_01.fbx")
const CALENDAR = preload("res://assets/escape/kitchen/psx_prop_calendar_01.fbx")
const SHELF = preload("res://assets/escape/kitchen/psx_prop_wall_shelf_01.fbx")
const PLASTER = preload("res://assets/escape/kitchen/psx_house_wallpaper_01.png")
const TILES = preload("res://assets/escape/kitchen/psx_house_kitchen_tiles_01.png")
const BOARDS = preload("res://assets/environment/visual_reset/HouseVisual_boards.jpg")
const Assets = preload("res://assets/environment/EnvironmentAssets.gd")
const Ghost = preload("res://escape/EscapeGhost.gd")
const AimFocus = preload("res://interaction/AimFocus.gd")
const EXIT_Z := -7.25
const CUTTER_POINT := Vector3(-3.88,0.79,-3.62)
const PLAYER_LAYER := 4
const GHOST_LAYER := 8

var art := Node3D.new()
var player := CharacterBody3D.new()
var camera := Camera3D.new()
var spirit := Ghost.new()
var focus := AimFocus.new()
var main_env := Environment.new()
var beam := SpotLight3D.new()
var low_light := OmniLight3D.new()
var step_audio := AudioStreamPlayer3D.new()
var chain_audio := AudioStreamPlayer3D.new()
var hands: Node3D
var hands_anim: AnimationPlayer
var status := Label.new()
var hint := Label.new()
var objective := Label.new()
var cut_bar := ProgressBar.new()
var sprint_bar := ProgressBar.new()
var curtain := ColorRect.new()
var hud := CanvasLayer.new()
var door: Node3D
var door_body: StaticBody3D
var cutters: Node3D
var chain_meshes: Array[Node3D] = []
var targets: Dictionary = {}
var nav := AStar3D.new()
var dimensions: Dictionary = {}
var materials: Dictionary = {}
var probe := SphereShape3D.new()

var blackout := false
var cycle := 0
var remaining := 0.0
var holding_cutters := false
var broken := 0
var door_open := false
var cutting := -1
var cut_time := 0.0
var capture_started := false
var ended := false
var escaped := false
var last_seen := Vector3.ZERO
var last_light_stop := Vector3.ZERO
var next_step := 0.0
var stamina := 1.0
var exhausted := false
var bob_phase := 0.0
var shown_target := ""
var scare_view: SubViewport
var scare_camera: Camera3D
var scare_display: TextureRect

func _ready() -> void:
	add_child(art)
	_build_house()
	add_child(player)
	_capsule(player,0.25,PLAYER_LAYER,1|GHOST_LAYER)
	player.position = Vector3(0,0,0.35)
	camera.position.y = 1.55
	camera.near = 0.025
	camera.fov = 77
	player.add_child(camera)
	camera.make_current()
	_setup_lights()
	_setup_hands()
	_setup_hud()
	add_child(spirit)
	_capsule(spirit,0.25,GHOST_LAYER,1|PLAYER_LAYER)
	spirit.position = Vector3(0.04,0,-3.45)
	spirit.back_to(player.position,1.0)
	step_audio.position.y = 0.08
	spirit.add_child(step_audio)
	step_audio.max_distance = 13
	step_audio.unit_size = 2.2
	step_audio.volume_db = -2
	add_child(chain_audio)
	chain_audio.position = Vector3(0,1.28,EXIT_Z+0.1)
	chain_audio.unit_size = 2.4
	step_audio.stream = footstep_sample
	_setup_route()
	remaining = torch_on_seconds
	_update_light()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _capsule(body: CharacterBody3D, radius: float, layer: int, mask: int) -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = 1.72
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.height * 0.5
	body.add_child(collider)
	body.collision_layer = layer
	body.collision_mask = mask
	body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	body.safe_margin = 0.003

func _box_body(parent: Node3D, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = center
	parent.add_child(body)
	return body

func _fit(scene: PackedScene, label: String, center: Vector3, size: Vector3, texture: Texture2D = null, yaw := 0.0) -> Node3D:
	var visual := scene.instantiate() as Node3D
	if !dimensions.has(scene):
		var meshes: Array = []
		Assets._measure(visual,Transform3D.IDENTITY,meshes)
		var aggregate: AABB = meshes[0]
		for bounds in meshes:
			aggregate = aggregate.merge(bounds)
		dimensions[scene] = aggregate
	var source: AABB = dimensions[scene]
	var factor := size/source.size.max(Vector3.ONE*0.001)
	var root := Node3D.new()
	root.name = label
	root.position = center
	root.rotation.y = yaw
	art.add_child(root,true)
	root.add_child(visual)
	visual.transform = Transform3D(Basis.from_scale(factor),-source.get_center()*factor)*visual.transform
	_filter(visual,texture)
	return root

func _filter(root: Node3D, texture: Texture2D = null) -> void:
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		for index in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(index) as StandardMaterial3D
			if source == null:
				continue
			var key := [source, texture]
			if !materials.has(key):
				var finish := source.duplicate() as StandardMaterial3D
				finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
				if texture:
					finish.albedo_color = Color.WHITE
					finish.albedo_texture = texture
					finish.uv1_triplanar = true
					finish.uv1_world_triplanar = true
					finish.uv1_scale = Vector3.ONE * 0.65
					finish.roughness = 0.91
				materials[key] = finish
			mesh.set_surface_override_material(index,materials[key])

func _wall(a: Vector2, b: Vector2, texture: Texture2D = PLASTER, height := 2.54, bottom := 0.0) -> void:
	var along_x := is_equal_approx(a.y,b.y)
	var length := a.distance_to(b)
	var center := Vector3((a.x+b.x)*0.5,bottom+height*0.5,(a.y+b.y)*0.5)
	_fit(WALL,"Wall",center,Vector3(length,height,0.16),texture,0.0 if along_x else PI/2.0)
	_box_body(art,center,Vector3(length,height,0.16) if along_x else Vector3(0.16,height,length))

func _partition(x: float, openings: Array[Vector2], texture: Texture2D) -> void:
	var start := -7.25
	for opening in openings:
		_wall(Vector2(x,start),Vector2(x,opening.x),texture)
		_wall(Vector2(x,opening.x),Vector2(x,opening.y),texture,0.39,2.15)
		var jamb := FRAME.instantiate() as Node3D
		jamb.position = Vector3(x,0,(opening.x+opening.y)*0.5)
		jamb.rotation.y = PI/2.0
		art.add_child(jamb)
		_filter(jamb)
		start = opening.y
	_wall(Vector2(x,start),Vector2(x,1.05),texture)

func _build_house() -> void:
	_wall(Vector2(-5.3,1.05),Vector2(3.27,1.05))
	_wall(Vector2(-5.3,-7.25),Vector2(-5.3,1.05),TILES)
	_wall(Vector2(3.27,-7.25),Vector2(3.27,1.05))
	_wall(Vector2(-5.3,EXIT_Z),Vector2(-0.49,EXIT_Z))
	_wall(Vector2(0.49,EXIT_Z),Vector2(3.27,EXIT_Z))
	_wall(Vector2(-0.49,EXIT_Z),Vector2(0.49,EXIT_Z),PLASTER,0.39,2.15)
	_partition(-1.83,[Vector2(-6.11,-5.05),Vector2(-2.58,-1.52)],TILES)
	_partition(1.65,[Vector2(-6.3,-5.26),Vector2(-1.93,-0.89)],PLASTER)
	_fit(FLOOR,"KitchenTile",Vector3(-3.56,-0.042,-3.1),Vector3(3.47,0.084,8.31))
	_fit(FLOOR,"HallBoards",Vector3(0.72,-0.042,-3.1),Vector3(5.1,0.084,8.31),BOARDS)
	_fit(CEILING,"Ceiling",Vector3(-1.015,2.55,-3.1),Vector3(8.57,0.056,8.31))
	_fit(FLOOR,"Porch",Vector3(0,-0.042,-8.49),Vector3(3.35,0.084,2.5),BOARDS)
	_wall(Vector2(-1.67,-9.8),Vector2(-1.67,EXIT_Z))
	_wall(Vector2(1.67,-9.8),Vector2(1.67,EXIT_Z))
	_wall(Vector2(-1.67,-9.8),Vector2(1.67,-9.8))
	var furnishings := Assets.new()
	furnishings.place(art,"Rusty fridge",Vector3(-4.59,0,-6.44),Vector3.AXIS_Y,1.8,0,true)
	furnishings.place(art,"Oven",Vector3(-4.82,0,-5.13),Vector3.AXIS_Y,0.87,90,true)
	furnishings.place(art,"Kitchen sink",Vector3(-4.89,0,-2.16),Vector3.AXIS_Y,1.12,90,true)
	var counter := _fit(CABINET,"Worktop",Vector3(-4.44,0.39,-3.62),Vector3(1.44,0.78,0.96))
	_box_body(art,counter.position,Vector3(1.44,0.78,0.96))
	furnishings.place(art,"Pizza box",Vector3(-4.73,0.785,-3.84),Vector3.AXIS_X,0.35,15)
	_fit(CALENDAR,"Calendar",Vector3(-5.195,1.64,-3.72),Vector3(0.28,0.42,0.027),null,PI/2.0)
	_fit(SHELF,"KitchenShelf",Vector3(-4.08,1.45,-7.01),Vector3(1.05,0.08,0.36))
	furnishings.place(art,"Large window",Vector3(-4.06,1.02,-7.15),Vector3.AXIS_X,1.38)
	furnishings.place(art,"Small window",Vector3(-1.1,1.12,-7.15),Vector3.AXIS_X,0.78)
	furnishings.place(art,"Ceiling light",Vector3(-3.38,2.16,-3.98),Vector3.AXIS_Y,0.42)
	furnishings.place(art,"Ceiling light",Vector3(0,2.19,-4.74),Vector3.AXIS_Y,0.36)
	furnishings.place(art,"Worn couch - pizza drop",Vector3(-1.15,0,-0.02),Vector3.AXIS_Z,1.02,90,true)
	furnishings.place(art,"Floor lamp",Vector3(-1.42,0,-2.96),Vector3.AXIS_Y,1.42)
	cutters = CUTTERS.instantiate() as Node3D
	cutters.position = CUTTER_POINT
	cutters.rotation.y = 0.65
	art.add_child(cutters)
	_target("cutters",cutters,CUTTER_POINT+Vector3.UP*0.06,Vector3(0.44,0.18,0.52))

	var door_frame := FRAME.instantiate() as Node3D
	door_frame.position.z = EXIT_Z+0.015
	art.add_child(door_frame)
	_filter(door_frame)
	_fit(EXIT_SIGN,"ExitSign",Vector3(0,2.36,EXIT_Z+0.095),Vector3(0.49,0.16,0.036))
	door = DOOR.instantiate() as Node3D
	door.position = Vector3(-0.48,0,EXIT_Z+0.035)
	art.add_child(door)
	_filter(door)
	door_body = _box_body(door,Vector3(0.48,1.07,0),Vector3(0.96,2.14,0.11))
	door_body.set_meta("interaction_key","door")
	focus.register("door",door,door_body)
	for index in 3:
		var chain := CHAIN.instantiate() as Node3D
		chain.name = "Chain%d" % index
		chain.scale.x = 0.78
		chain.position = Vector3(0,0.26+index*0.35,EXIT_Z+0.113)
		art.add_child(chain)
		_filter(chain)
		chain_meshes.append(chain)
		_target("chain%d" % index,chain,chain.position+Vector3(0,0.96,0.055),Vector3(0.98,0.23,0.12))

func _target(key: String, model: Node3D, center: Vector3, size: Vector3) -> void:
	focus.area(key,model,center,size)
	targets[key] = model.get_child(-1) as Area3D

func _setup_lights() -> void:
	main_env.background_mode = Environment.BG_COLOR
	main_env.background_color = Color("10111b")
	main_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	main_env.ambient_light_color = Color("aab3cb")
	main_env.ambient_light_sky_contribution = 0
	var environment := WorldEnvironment.new()
	environment.environment = main_env
	add_child(environment)
	beam.light_color = Color("ffdab1")
	beam.light_energy = 4.2
	beam.spot_range = 10.0
	beam.spot_angle = 39
	beam.spot_attenuation = 1.65
	beam.shadow_enabled = true
	beam.light_cull_mask = 1|4
	beam.position = Vector3(-0.09,-0.06,0.08)
	camera.add_child(beam)
	low_light.light_color = Color("9daed2")
	low_light.light_energy = 0.095
	low_light.omni_range = 3.3
	low_light.shadow_enabled = true
	low_light.light_cull_mask = 1
	camera.add_child(low_light)

func _setup_hands() -> void:
	hands = HANDS.instantiate() as Node3D
	camera.add_child(hands)
	for embedded in hands.find_children("*","Camera3D",true,false):
		embedded.current = false
	for light in hands.find_children("*","Light3D",true,false):
		light.visible = false
	camera.make_current()
	_filter(hands)
	for mesh in hands.find_children("*","MeshInstance3D",true,false):
		mesh.layers = 2
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if !String(mesh.name).begins_with("FP_Props"):
			continue
		for index in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(index) as StandardMaterial3D
			if source == null or source.resource_name.begins_with("fl_"):
				continue
			var hidden := source.duplicate() as StandardMaterial3D
			hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			hidden.albedo_color.a = 0.0
			mesh.set_surface_override_material(index,hidden)
	if hands.find_children("*","AnimationPlayer",true,false).is_empty():
		return
	hands_anim = hands.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	hands_anim.play(&"R_hidden")
	hands_anim.advance(0.0)
	hands_anim.stop(true)
	hands_anim.get_animation(&"flashlight_idle").loop_mode = Animation.LOOP_LINEAR
	hands_anim.play(&"flashlight_idle")
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.12,-0.08,0)
	fill.omni_range = 0.6
	fill.light_energy = 0.29
	fill.light_cull_mask = 2
	camera.add_child(fill)
	beam.visibility_changed.connect(func(): fill.visible = beam.visible)

func _setup_hud() -> void:
	add_child(hud)
	for label in [objective,hint,status]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",15)
		label.add_theme_constant_override("outline_size",6)
		label.add_theme_color_override("font_color",Color("efe5ce"))
		label.size.x = 640
		hud.add_child(label)
	objective.text = "The delivery is over. Find a way out."
	objective.position.y = 14
	hint.position.y = 296
	status.position.y = 324
	hud.add_child(cut_bar)
	cut_bar.position = Vector2(247,321)
	cut_bar.size = Vector2(146,8)
	cut_bar.max_value = seconds_per_chain
	cut_bar.show_percentage = false
	hud.add_child(sprint_bar)
	sprint_bar.position = Vector2(18,334)
	sprint_bar.size = Vector2(122,9)
	sprint_bar.max_value = 1
	sprint_bar.step = 0
	sprint_bar.show_percentage = false
	curtain.color = Color.BLACK
	curtain.size = Vector2(640,360)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.hide()
	hud.add_child(curtain)

func _setup_route() -> void:
	probe.radius = 0.254
	var nodes := [
		Vector3(0,0,-0.8),Vector3(0,0,-2.04),Vector3(0,0,-4.08),Vector3(0,0,-5.58),
		Vector3(-1.83,0,-2.04),Vector3(-2.62,0,-2.04),Vector3(-2.62,0,-4.45),
		Vector3(-2.62,0,-5.58),Vector3(-1.83,0,-5.58),Vector3(1.65,0,-1.4),
		Vector3(2.40,0,-1.4),Vector3(2.40,0,-3.6),Vector3(2.40,0,-5.78),Vector3(1.65,0,-5.78),
		Vector3(0,0,-6.46),Vector3(-3.37,0,-2.04),Vector3(-3.37,0,-5.58),
	]
	for index in nodes.size():
		nav.add_point(index,nodes[index])
	for edge in [[0,1],[1,2],[2,3],[3,14],[1,4],[4,5],[5,6],[6,7],[7,8],[8,3],
		[0,9],[9,10],[10,11],[11,12],[12,13],[13,3],[5,15],[7,16]]:
		nav.connect_points(edge[0],edge[1])

func _clear(from: Vector3, to: Vector3, collision_mask := 1) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform.origin = from + Vector3.UP*0.7
	query.motion = to-from
	query.collision_mask = collision_mask
	return get_world_3d().direct_space_state.cast_motion(query)[0] > 0.999

func _reachable(from: Vector3) -> int:
	var best := -1
	var distance := INF
	for index in nav.get_point_ids():
		var where := nav.get_point_position(index)
		var candidate := where.distance_squared_to(from)
		if candidate < distance and _clear(from,where):
			best = index
			distance = candidate
	return best

func _chase_target() -> Vector3:
	if _clear(spirit.position,player.position):
		return player.position
	var start := _reachable(spirit.position)
	var goal := _reachable(player.position)
	if start < 0 or goal < 0:
		return spirit.position
	var route := nav.get_point_path(start,goal)
	for index in range(route.size()-1,-1,-1):
		if _clear(spirit.position,route[index]):
			return route[index]
	return spirit.position

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and !event.echo:
		if event.keycode == KEY_R and ended:
			get_tree().reload_current_scene()
			return
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if event.is_action_pressed("interact") and !blackout and !capture_started and !ended:
			_interact(_aim())
	if event is InputEventMouseButton and event.pressed and !ended and !capture_started:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and !capture_started and !ended:
		player.rotate_y(-event.relative.x*0.003)
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*0.003,-1.38,1.38)

func _aim_hit() -> Dictionary:
	var origin := camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(origin,origin-camera.global_basis.z*2.5,3,[player.get_rid()])
	ray.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(ray)

func _aim() -> String:
	var hit := _aim_hit()
	return "" if hit.is_empty() else hit.collider.get_meta("interaction_key","")

func _interact(target: String) -> void:
	if target == "cutters" and !holding_cutters:
		holding_cutters = true
		focus.select("")
		(targets["cutters"] as Area3D).collision_layer = 0
		cutters.hide()
	elif target.begins_with("chain") and holding_cutters:
		cutting = target.trim_prefix("chain").to_int()
		cut_time = 0.0
	elif target == "door" and broken == chain_meshes.size() and !door_open:
		door_open = true
		if hands_anim: hands_anim.play(&"door_push",0.12)
		var tween := create_tween()
		tween.tween_property(door,"rotation:y",-PI*0.55,0.38).set_trans(Tween.TRANS_CUBIC)
		tween.finished.connect(func():
			door_body.collision_layer = 0
			if hands_anim: hands_anim.play(&"flashlight_idle",0.2)
		)

func _update_cut(dt: float, target: String) -> void:
	if cutting < 0:
		return
	if blackout or !Input.is_action_pressed("interact") or target != "chain%d" % cutting:
		cutting = -1
		cut_time = 0.0
		return
	cut_time += dt
	if cut_time < seconds_per_chain:
		return
	var index := cutting
	var chain := chain_meshes[index]
	cutting = -1
	cut_time = 0.0
	broken += 1
	(targets["chain%d" % index] as Area3D).collision_layer = 0
	focus.select("")
	var drop := create_tween().set_parallel()
	drop.tween_property(chain,"position",Vector3(0, -0.84, EXIT_Z+0.44+index*0.1),0.33).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_property(chain,"rotation",Vector3(1.45,0.05,0.43*(index+1)),0.37)
	chain_audio.stream = chain_snap_sample
	chain_audio.pitch_scale = 0.99+index*0.11
	if chain_audio.stream:
		chain_audio.play()
	drop.finished.connect(func():
		if !capture_started and chain_drop_sample:
			chain_audio.stream = chain_drop_sample
			chain_audio.pitch_scale = 0.78+index*0.12
			chain_audio.play()
	)

func _update_light() -> void:
	beam.visible = !blackout
	low_light.visible = blackout
	hands.visible = !blackout
	curtain.visible = blackout
	curtain.color = Color(0.002,0.003,0.007,blackout_opacity)
	main_env.ambient_light_energy = 0.012 if blackout else 0.17
	objective.visible = !blackout
	sprint_bar.visible = !blackout
	if blackout:
		focus.select("")
		hint.hide()
		status.hide()
		cut_bar.hide()

func _cycle(dt: float) -> void:
	remaining -= dt
	if remaining > 0.0:
		return
	remaining += torch_on_seconds if blackout else torch_off_seconds
	_set_blackout(!blackout)

func _set_blackout(active: bool) -> void:
	blackout = active
	if blackout:
		last_seen = spirit.position
		cycle += 1
		spirit.switch(Ghost.State.CHASE)
		next_step = 0.0
		cutting = -1
		cut_time = 0.0
	else:
		last_light_stop = spirit.position
		spirit.velocity = Vector3.ZERO
		spirit.back_to(player.position,1.0)
		spirit.switch(Ghost.State.BACK_IDLE)
	_update_light()

func _move_player(dt: float) -> void:
	var axis := Input.get_vector("walk_left","walk_right","walk_forward","walk_back")
	var sprinting := !axis.is_zero_approx() and Input.is_action_pressed("sprint") and !exhausted
	stamina = clampf(stamina + (-dt/4.0 if sprinting else dt/6.0),0.0,1.0)
	if stamina <= 0.00001:
		exhausted = true
	elif stamina > 0.2500001:
		exhausted = false
	sprint_bar.value = stamina
	player.velocity = player.basis*Vector3(axis.x,0,axis.y)*(4.5 if sprinting else 3.0)
	player.move_and_slide()
	var moving := player.get_position_delta().length_squared() > 0.000001
	if moving:
		bob_phase += TAU*(2.55 if sprinting else 2.0)*dt
	camera.position.y = move_toward(camera.position.y,1.55+(sin(bob_phase)*0.04 if moving else 0.0),dt*1.1)

func _contact(body: CharacterBody3D, other: CharacterBody3D) -> bool:
	for index in body.get_slide_collision_count():
		if body.get_slide_collision(index).get_collider() == other:
			return true
	return false

func _move_ghost(dt: float) -> void:
	var start := spirit.position
	if blackout:
		var goal := _chase_target()
		var heading := goal-start
		spirit.face(heading,dt,12.0)
		spirit.velocity = heading.normalized()*minf(2.22,heading.length()/dt)
		spirit.move_and_slide()
		if _contact(spirit,player):
			_capture()
			return
		if start.distance_squared_to(spirit.position) > 0.00001:
			next_step -= dt
			if next_step <= 0.0:
				next_step = 0.43
				if step_audio.stream:
					step_audio.pitch_scale = 0.63 if step_audio.pitch_scale > 0.65 else 0.69
					step_audio.play()
	else:
		var away := (start-player.position).normalized()
		spirit.back_to(player.position,dt)
		var can_walk := start.z > -5.1 and absf(start.x) < 0.8 and away.dot(Vector3.FORWARD) > 0.72
		can_walk = can_walk and player.position.distance_to(start) > 1.25 and _clear(start,start+Vector3.FORWARD*0.4)
		spirit.switch(Ghost.State.WALK_AWAY if can_walk else Ghost.State.BACK_IDLE)
		spirit.velocity = Vector3.FORWARD*0.32 if can_walk else Vector3.ZERO
		spirit.move_and_slide()

func _physics_process(dt: float) -> void:
	if capture_started or ended:
		return
	_cycle(dt)
	_move_player(dt)
	if door_open and player.position.z < EXIT_Z-0.78:
		_escape()
		return
	if blackout and _contact(player,spirit):
		_capture()
		return
	_move_ghost(dt)
	if blackout or capture_started:
		return
	var target := _aim()
	_update_cut(dt,target)
	shown_target = target
	focus.select(target if target != "door" or broken == chain_meshes.size() else "")
	hint.visible = !target.is_empty()
	if target == "cutters":
		hint.text = "E   Take bolt cutters"
	elif target.begins_with("chain"):
		hint.text = "Hold E   Cut chain" if holding_cutters else "Find something to cut the chains"
	elif target == "door":
		hint.text = "E   Open exit" if broken == chain_meshes.size() else "The exit is chained"
	cut_bar.visible = cutting >= 0
	cut_bar.value = cut_time
	status.visible = !cut_bar.visible
	status.text = "%d / %d chains cut" % [broken,chain_meshes.size()] if holding_cutters else ""

func _escape() -> void:
	escaped = true
	ended = true
	curtain.hide()
	beam.show()
	hint.show()
	hint.text = "You made it outside.   R   Restart"
	status.hide()
	objective.hide()
	cut_bar.hide()
	sprint_bar.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _capture() -> void:
	if capture_started:
		return
	capture_started = true
	spirit.switch(Ghost.State.SCARE)
	for control in [objective,hint,status,cut_bar,sprint_bar]:
		control.hide()
	curtain.show()
	curtain.color = Color.BLACK
	step_audio.stop()
	chain_audio.stop()
	_show_face()
	await get_tree().create_timer(0.66).timeout
	scare_display.queue_free()
	scare_view.queue_free()
	await get_tree().create_timer(0.32).timeout
	ended = true
	if quit_on_standalone_capture and OS.has_feature("standalone") and !OS.has_feature("web") and !EngineDebugger.is_active():
		get_tree().quit()
	else:
		hud.move_child(hint,-1)
		hint.show()
		hint.text = "R   Restart"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _show_face(from_behind := false) -> void:
	scare_view = SubViewport.new()
	scare_view.size = Vector2i(640,360)
	scare_view.own_world_3d = true
	scare_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(scare_view)
	var scene := Node3D.new()
	scare_view.add_child(scene)
	var background := WorldEnvironment.new()
	background.environment = Environment.new()
	background.environment.background_mode = Environment.BG_COLOR
	background.environment.background_color = Color("09080c")
	scene.add_child(background)
	var model := spirit.make_rig(scene)
	var animation := Ghost.animation_player(model)
	if from_behind:
		model.rotation.y = PI
	animation.play(&"Idle" if from_behind else &"Lunge")
	animation.advance(0.0)
	var camera_rig := Node3D.new()
	scene.add_child(camera_rig)
	scare_camera = Camera3D.new()
	scare_camera.near = 0.015
	camera_rig.add_child(scare_camera)
	_frame_scare(scare_camera)
	scare_camera.make_current()
	var key := OmniLight3D.new()
	key.position = Vector3(0.35,1.79,0.8)
	key.light_color = Color("ffe1c2")
	key.light_energy = 2.45
	key.omni_range = 2.0
	scene.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-0.44,1.9,0.09)
	rim.light_color = Color("a9b5d6")
	rim.light_energy = 1.4
	rim.omni_range = 1.4
	scene.add_child(rim)
	scare_display = TextureRect.new()
	scare_display.size = Vector2(640,360)
	scare_display.texture = scare_view.get_texture()
	scare_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(scare_display)

func _frame_scare(view: Camera3D) -> void:
	view.fov = 37
	view.position = Vector3(0.026,1.69,0.70)
	view.look_at(Vector3(0,1.67,0.045))

# Public builds omit the licensed prop packs. Keep their original pivots.
func optional_prop(path: String) -> PackedScene:
	if ResourceLoader.exists(path):
		return load(path)
	var root := Node3D.new()
	var parts := []
	match path.get_file():
		"Door.glb":
			parts = [[Vector3(.48,1.04,0),Vector3(.96,2.08,.07)],[Vector3(.84,1,.06),Vector3(.15,.04,.06)]]
		"DoorFrame.glb":
			parts = [[Vector3(-.53,1.05,0),Vector3(.09,2.1,.16)],[Vector3(.53,1.05,0),Vector3(.09,2.1,.16)],[Vector3(0,2.14,0),Vector3(1.15,.1,.16)]]
		"Chain.glb": parts = [[Vector3(0,.96,0),Vector3(1.25,.045,.04)]]
		"ExitSign.glb","Keypad.glb": parts = [[Vector3.ZERO,Vector3(.17,.27,.09)]]
	for part in parts:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[1]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("45332b") if part[1].y > .5 else Color("857661")
		box.material = mat
		mesh.mesh = box
		mesh.position = part[0]
		root.add_child(mesh)
		mesh.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	return packed
