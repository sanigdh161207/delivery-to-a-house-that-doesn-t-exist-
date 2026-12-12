extends Node3D

var room_finish = preload("res://demo_art/room_finish.gd").new()

var decor = preload("res://demo_art/dressing.gd").new(room_finish)
var vignette = ColorRect.new()

const DemoSprites = preload("res://demo_art/held_light.gd")
const Art = preload("res://art.gd")
var steps = AudioStreamPlayer3D.new()
var step_time = 0.0
var captured = false
var portrait: Texture2D
const GHOST_PNG = "res://demo_art/ghost.png"
const REAR_PNG = "res://demo_art/back.png"

func load_sprite(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	# Allow a first command-line launch before the editor imports new artwork.
	return ImageTexture.create_from_image(Image.load_from_file(path))

# Map grows along -Z. Each tile is one metre. # and X block navigation.
const ROOMS = [
	[
		"#####.#####",
		"#.........#",
		"#.C.....T.#",
		"#.C.......#",
		"#.........#",
		"#......B..#",
		"#.........#",
		"########.##"
	],
	[
		"#.........#",
		"#..a......#",
		"#...XXX...#",
		"#...XXX...#",
		"#.......b.#",
		"#.........#",
		"#.........#",
		"##.########"
	],
	[
		"#.........#",
		"#...XX....#",
		"#...XX....#",
		"#.........#",
		"#.....XXX.#",
		"#.........#",
		"#.........#",
		"########.##"
	],
	[
		"#.........#",
		"#.XXX.....#",
		"#.........#",
		"#....XXX..#",
		"#.........#",
		"#.........#",
		"#.........#",
		"#####E#####"
	]
]
const RELICS = {"a": "Bell", "b": "Porcelain doll"}
const NAMES = ["PARLOUR", "DINING", "STORE", "KITCHEN"]
var path = AStarGrid2D.new()
var assets = preload("res://assets/environment/EnvironmentAssets.gd").new(path,decor)
var furniture = preload("res://assets/environment/Furnishings.gd").new(assets)
var visual_reset := preload("res://assets/environment/HouseVisualReset.gd").new()
const HouseWalls = preload("res://assets/environment/HouseWalls.gd")
var walls
var branches
var world = Node3D.new()
var nav_root = Node3D.new()
var nav_room_count = 0
var nav_generation = 0
var player = CharacterBody3D.new()
var cam = Camera3D.new()
var beam = SpotLight3D.new()
var spirit = Node3D.new()
var animator = preload("res://assets/ghost/GhostAnimator.gd").new()
var ghost_model := preload("res://assets/ghost/CurseModel.gd").new()
var openings = []
var preview_layer: CanvasLayer
var env = Environment.new()
var hud = Label.new()
var hint = Label.new()
var shade = ColorRect.new()
var hand = Polygon2D.new()
var stage = 0
var disturbed = []
var points = {}
var focus = preload("res://interaction/AimFocus.gd").new()
var stamina := 1.0
var exhausted := false
var bob_phase := 0.0
var sprint_bar := ProgressBar.new()
var target = ""
var dark = false
var cycle = 0
var timer = 6.0
var charge = 45.0
var spare = true
var ended = false
var notice = ""
var hold = 0.0
var route = []
var repath = 0.0
var approach_off_grid = false
var sounds = AudioStreamPlayer.new()
var porch = OmniLight3D.new()
var ceiling = OmniLight3D.new()
var emergency = OmniLight3D.new()
var adapted_light := OmniLight3D.new()
var inspection = false
var diagnostic = Label.new()


func setup_lights():
	# Explicit environment for both the live viewport and external scene previews.
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1e2030")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = 0.0
	env.ambient_light_color = Color("ffedd6")
	env.ambient_light_energy = 0.78
	var environment_node = WorldEnvironment.new()
	environment_node.environment = env
	add_child(environment_node)
	cam.make_current()
	cam.near = 0.05
	add_child(porch)
	porch.position = Vector3(5, 2.45, 1.9)
	porch.light_color = Color("ffd9aa")
	porch.omni_range = 4.5
	porch.light_energy = 1.12
	add_child(ceiling)
	ceiling.position = Vector3(4.5, 2.27, -3.25)
	ceiling.light_color = Color("ffe2b8")
	ceiling.omni_range = 7.5
	ceiling.light_energy = 2.65
	add_child(emergency)
	emergency.position = Vector3(7.1, 2.25, -3.4)
	emergency.light_color = Color("9ebaff")
	emergency.omni_range = 6.5
	emergency.light_energy = 2.1
	cam.add_child(adapted_light)
	adapted_light.position = Vector3(0,-0.18,0.12)
	adapted_light.light_color = Color("99adcf")
	adapted_light.omni_range = 3.8
	adapted_light.omni_attenuation = 1.35
	adapted_light.shadow_enabled = true


func update_lighting():
	porch.visible = stage < 2
	ceiling.visible = stage < 2
	emergency.visible = stage == 2 or stage == 3
	env.ambient_light_color = Color("e1bfa9") if stage < 2 else Color("a599c6")
	env.ambient_light_energy = 0.35 if stage < 2 else (0.31 if stage < 4 else 0.126)
	var adaptation := 0.0
	if dark:
		adaptation = smoothstep(0.22, 1.25, 2.0 + cycle * 0.55 - timer)
		env.ambient_light_energy = 0.006
	adapted_light.visible = dark
	adapted_light.light_energy = adaptation * 0.3
	beam.visible = stage == 4 and !dark and (timer > 0.7 or sin(timer * 30) > -0.2)
	shade.visible = dark and !inspection
	shade.color = Color(0.008,0.009,0.019,lerpf(1.0,0.60,adaptation))
	vignette.visible = !inspection
	vignette.material.set_shader_parameter("beam", float(beam.visible))
	hand.visible = stage >= 3
	hand.modulate = Color(0.34,0.43,0.59) if dark else Color.WHITE
	spirit.visible = stage >= 2
	diagnostic.visible = inspection
	if inspection:
		diagnostic.text = (
			"F3   /   UNSHADED   •   stage %d   •   dark %s   •   camera %s"
			% [stage, dark, cam.is_current()]
		)


func inspect_lighting(enabled):
	inspection = enabled
	decor.inspect(enabled)
	var shading = BaseMaterial3D.SHADING_MODE_UNSHADED if enabled else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	for parent in [world, spirit]:
		for mesh in parent.find_children("*","MeshInstance3D",true,false):
			if mesh.material_override == decor.paint.shadow:
				continue
			for index in mesh.mesh.get_surface_count():
				var material = mesh.get_active_material(index)
				if material is StandardMaterial3D:
					material.shading_mode = shading
	update_lighting()


func box(parent, p, size, color, solid = false):
	var m = MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = size
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	m.material_override = mat
	parent.add_child(m)
	m.position = p
	if solid:
		var body = StaticBody3D.new()
		var col = CollisionShape3D.new()
		col.shape = BoxShape3D.new()
		col.shape.size = size
		body.add_child(col)
		m.add_child(body)
	return m

func wall(p: Vector3, size: Vector3, style: String, visual_top := 0.0) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = p
	world.add_child(body)
	var render_size := size + Vector3.UP * visual_top
	walls.add(AABB(p-size*0.5,render_size),style)


func sign_at(txt, p):
	var l = Label3D.new()
	l.text = txt
	l.pixel_size = 0.004
	l.font_size = 40
	l.modulate = Color("f5d199")
	l.shaded = false
	if txt in ["TORCH","CELL"]:
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		l.outline_size = 6
	else:
		l.modulate = Color("2c1b1c")
		l.outline_size = 0
		l.pixel_size = 0.0046 if txt == "EXIT" else 0.0034
		if txt in NAMES:
			l.pixel_size = 0.00304
		l.shaded = true

	world.add_child(l)
	l.position = p
	return l


func build():
	focus.reset()
	for child in world.get_children():
		world.remove_child(child)
		child.queue_free()
	walls = HouseWalls.new(visual_reset)
	points.clear()
	openings.clear()
	var rooms = [0, 1]
	for i in disturbed.size():
		rooms.append(2)
	rooms.append(3)
	var refresh_nav = rooms.size() != nav_room_count
	if refresh_nav:
		for child in nav_root.get_children():
			nav_root.remove_child(child)
			child.free()
		nav_room_count = rooms.size()
		nav_generation += 1
	path.clear()
	path.region = Rect2i(0, 0, 23, rooms.size() * 8)
	path.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	path.update()
	for y in path.region.size.y:
		for x in range(11, 23):
			path.set_point_solid(Vector2i(x,y))
	var row = 0
	for r in rooms:
		var style: String = ["hall","dining","store","kitchen"][r]
		var floor_mesh = box(world, Vector3(5, -0.06, -row - 3.5), Vector3(11, 0.12, 8), "543729")
		if r in [1,3]:
			visual_reset.flooring(floor_mesh)
		box(world, Vector3(5, 3.05, -row - 3.5), Vector3(11, 0.1, 8), "493e40")
		if r == 0 or r == 2:
			visual_reset.rug(world,Vector3(5,0.012,-row-3))
		for y in 8:
			var z = -row - y
			for x in 11:
				var k = ROOMS[r][y][x]
				if (x == 10 and y == 4 and r in [0,1,3]) or (x == 0 and row == 0 and y in [3,6]):
					k = "."
				var p = Vector3(x, 0, z)
				if k in ["C","X"]:
					if k == "C" and y == 2:
						points[k] = p
				elif k in ["#", "E"] or (row == 0 and y == 0 and stage != 1):
					path.set_point_solid(Vector2i(x,-z))
					var door = k == "E" or k == "."
					if !door:
						wall(p+Vector3.UP*1.5,Vector3(1,3,1),"threshold" if r == 0 and y == 0 else style)
					else:
						var blocker = StaticBody3D.new()
						var shape = CollisionShape3D.new()
						shape.shape = BoxShape3D.new()
						shape.shape.size = Vector3(1,3,1)
						blocker.add_child(shape)
						world.add_child(blocker)
						blocker.position = p+Vector3.UP*1.5
						points[k] = p
						if k == "." and stage == 0:
							visual_reset.door(world,p,true,false)
							var note = box(
								world,
								p + Vector3(0, 1.55, 0.508),
								Vector3(0.48, 0.37, 0.012),
								"ffe4ac"
							)
							focus.area(".",note,note.global_position,Vector3(0.48,0.37,0.016))
							sign_at("NOTE", p + Vector3(0, 1.55, 0.52))
							box(world,p + Vector3(0,1.69,0.525),Vector3(0.024,0.024,0.025),"91352b")
						elif k == "E":
							var exit_door := visual_reset.door(world,p,false,false)
							focus.register("E",exit_door,blocker)
							sign_at("EXIT", p + Vector3(0, 1.62, 0.576))
						else:
							visual_reset.front_wall(world,p)
				elif k != "." and !disturbed.has(k):
					if (k == "T" and stage >= 3) or (k == "B" and stage >= 4):
						continue
					points[k] = p
					var obj = decor.prop(p,k,world,assets)
					var height = {"T":0.78,"B":0.78,"a":0.9,"b":0.94}[k]
					var size = {"T":Vector3(0.3,0.15,0.23),"B":Vector3(0.12,0.14,0.12),"a":Vector3(0.31,0.36,0.31),"b":Vector3(0.31,0.4,0.25)}[k]
					focus.area(k,obj,p+Vector3.UP*height,size)
					if k in ["T", "B"]:
						sign_at("TORCH" if k == "T" else "CELL", p + Vector3.UP * 1.18)
		decor.room(r,row,stage)
		furniture.decorate(world,r,row,stage,decor)
		if r in [0,1,3]:
			walls.doorway(self,world,Vector3(10,0,-row-4),PI/2,3.0,style)
		if r != 3:
			var opening = [8,2,8][r]
			openings.append(Vector3(opening,0,-row-7))
			walls.doorway(self,world,Vector3(opening,0,-row-7),0.0,3.0,style)
			var plate = box(world,Vector3(opening,2.52,-row-6.48),Vector3(0.92,0.22,0.046),"b8a182")
			sign_at(NAMES[rooms[int(row/8)+1]],plate.position+Vector3(0,0,0.028))
		else:
			walls.doorway(self,world,Vector3(5,0,-row-7),0.0,3.0,style)
		row += 8
	if stage <= 1:
		visual_reset.front_frame(world)
	if stage == 1:
		visual_reset.door(world,Vector3(5,0,0),true,true)
	branches = preload("res://assets/environment/HouseBranches.gd").new(self,world,path,assets)
	branches.build(rooms,row-8)
	if refresh_nav:
		if nav_generation == 1:
			branches.build_navigation(rooms,row-8,nav_root)
		else:
			_refresh_navigation(rooms.duplicate(),row-8,nav_generation)
	for x in [3, 7]:
		wall(Vector3(x, 1.5, 2), Vector3(1, 3, 4), "entry")
	wall(Vector3(5, 1.5, 4), Vector3(5, 3, 1), "entry")
	box(world, Vector3(5, -0.05, 2.25), Vector3(4, 0.1, 3.5), "543729")
	box(world, Vector3(5, 3.05, 2.25), Vector3(4, 0.1, 3.5), "493e40")
	decor.flush(world)
	walls.build(world)
	for model in world.get_children():
		if model.get_meta("model","") == "Worn couch - pizza drop":
			focus.register("C",model,model.find_children("*","StaticBody3D",true,false)[0])
	repath = 0
	visual_reset.apply_shell(world)
	room_finish.apply_to(world)
	if inspection:
		inspect_lighting(true)


func _refresh_navigation(rooms: Array, last_row: int, generation: int):
	# Removing and adding regions in the same navigation sync duplicates edges.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if generation == nav_generation:
		branches.build_navigation(rooms,last_row,nav_root)


func _ready():
	show()
	assets.visual_reset = visual_reset
	add_child(world)
	add_child(nav_root)
	add_child(player)
	player.position = Vector3(5, 0, 1.6)
	var col = CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	col.shape.radius = 0.25
	col.shape.height = 1.7
	col.position.y = 0.85
	player.add_child(col)
	player.add_child(cam)
	cam.position.y = 1.55
	setup_lights()
	cam.add_child(beam)
	beam.spot_range = 11
	beam.spot_angle = 42
	beam.spot_attenuation = 1.48
	beam.light_color = Color("ffd9b5")
	beam.light_energy = 5.15
	beam.position = Vector3(-0.04,0.088,0.69)
	beam.rotation = Vector3(-0.15,-0.085,0)
	beam.shadow_enabled = false
	# A second low-intensity lobe follows the beam's transform and flicker.
	var spill = SpotLight3D.new()
	spill.light_color = Color("f9c399")
	spill.spot_angle = 63
	spill.spot_range = 8
	spill.spot_attenuation = 2.0
	spill.light_energy = 1.15
	beam.add_child(spill)
	add_child(spirit)
	var ghost = Sprite3D.new()
	portrait = load_sprite(GHOST_PNG)
	var has_back = ResourceLoader.exists(REAR_PNG) or FileAccess.file_exists(REAR_PNG)
	ghost.texture = load_sprite(REAR_PNG) if has_back else portrait
	if !has_back:
		var hair = ShaderMaterial.new()
		hair.shader = preload("res://demo_art/hair.gdshader")
		hair.set_shader_parameter("sprite", portrait)
		ghost.material_override = hair
	# Piskel has four transparent rows above the head and below the feet.
	ghost.pixel_size = (1.8 * 128.0 / 120.0) / ghost.texture.get_height()
	ghost.position.y = 0.9
	ghost.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	ghost.visible = false
	ghost.layers = 0
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.shaded = true
	spirit.add_child(ghost)
	decor.ground_spirit(spirit)
	animator.shadow = spirit.get_child(-1)
	animator.rear = ghost
	animator.layers = 0
	spirit.add_child(animator)
	spirit.add_child(ghost_model)
	spirit.add_child(steps)
	steps.unit_size = 3
	add_child(sounds)
	add_child(vignette)
	vignette.size = Vector2(640,360)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.material = ShaderMaterial.new()
	vignette.material.shader = preload("res://demo_art/vignette.gdshader")
	add_child(hand)
	Art.torch(hand)
	DemoSprites.new().apply(hand.get_child(0))
	add_child(shade)
	shade.size = Vector2(640, 360)
	shade.visible = false
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(diagnostic)
	diagnostic.position = Vector2(10, 268)
	diagnostic.add_theme_font_size_override("font_size", 13)
	diagnostic.add_theme_constant_override("outline_size", 4)
	for l in [hud, hint]:
		add_child(l)
		l.size = Vector2(640, 48)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Color("f0e2d0"))
		l.add_theme_constant_override("outline_size", 4)
	add_child(sprint_bar)
	sprint_bar.position = Vector2(18,332)
	sprint_bar.size = Vector2(150,10)
	sprint_bar.max_value = 1
	sprint_bar.step = 0
	sprint_bar.value = 1
	sprint_bar.show_percentage = false
	sprint_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.position.y = 14
	hint.position.y = 306
	build()
	update_lighting()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(e):
	if e is InputEventMouseButton:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventMouseMotion and !ended and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		player.rotate_y(-e.relative.x * 0.003)
		cam.rotation.x = clamp(cam.rotation.x - e.relative.y * 0.003, -1.4, 1.4)
	if e is InputEventKey and e.pressed and !e.echo:
		if OS.is_debug_build() and e.keycode == KEY_F6:
			if !is_instance_valid(preview_layer):
				preview_layer = preload("res://assets/ghost/GhostPreview.gd").new()
				add_child(preview_layer)
			get_viewport().set_input_as_handled()
			return
		if e.keycode == KEY_F3 and !ended:
			inspect_lighting(!inspection)
		if e.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if e.keycode == KEY_R:
			get_tree().reload_current_scene()
		if e.is_action_pressed("interact") and !ended and !dark:
			target = focus.update(cam,player,stage,dark)
			interact()


func cue(freq, emitter = sounds):
	if DisplayServer.get_name() == "headless":
		return
	var wav = AudioStreamWAV.new()
	wav.mix_rate = 16000
	var bytes = PackedByteArray()
	for i in 4000:
		bytes.append(int(100 * sin(TAU * freq * i / 16000.0) * (1 - i / 4000.0)) & 255)
	wav.data = bytes
	emitter.stream = wav
	emitter.play()


func interact():
	if RELICS.has(target) and stage == 4:
		disturb(target)
		return
	if target == "." and stage == 0:
		stage = 1
	elif target == "C" and stage == 1:
		stage = 2
		spirit.position = Vector3(5, 0, -6)
		animator.manifest()
		notice = "The figurine fell. The front door slammed shut."
		hold = 3
	elif target == "T" and stage == 2:
		stage = 3
		hold = 0
	elif target == "B" and stage == 3:
		stage = 4
	elif target == "E" and stage == 4:
		finish("OUTSIDE   /   You made it.")
		return
	else:
		return
	cue(65 if stage == 2 else 380)
	target = ""
	build()


func finish(msg):
	ended = true
	sprint_bar.hide()
	focus.select("")
	shade.visible = true
	diagnostic.visible = false
	shade.color = Color("48121b") if dark else Color("142927")
	if captured:
		ghost_model.capture()
		var face = Sprite2D.new()
		face.texture = portrait
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		face.scale = Vector2(1536,1536) / portrait.get_size()
		face.position = Vector2(284,697)
		shade.add_child(face)
		shade.color = Color("16080e")
		# Keep the scene blacked out. Only the last two frames break through
		# on confirmed capture, followed by the original portrait.
		face.hide()
		hint.hide()
		var strike = Sprite2D.new()
		strike.position = Vector2(320,180)
		strike.scale = Vector2(3,3)
		strike.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shade.add_child(strike)
		animator.lunge()
		strike.texture = animator.PACK.get_frame_texture(&"chase",4)
		animator.frame_changed.connect(func():
			strike.texture = animator.PACK.get_frame_texture(&"chase",5)
		,CONNECT_ONE_SHOT)
		animator.lunge_finished.connect(func():
			strike.queue_free()
			face.show()
			hint.show()
		,CONNECT_ONE_SHOT)
	hud.text = ""
	hint.position.y = 300 if captured else 160
	hint.text = msg + "\nR   /   Restart"
	cue(44 if dark else 640)


func tile(p):
	return Vector2i(roundi(p.x), roundi(-p.z))


func hunt(dt):
	step_time -= dt
	if step_time <= 0:
		step_time = 0.68 / (1 + cycle * 0.16)
		cue(86 if cycle%2 else 72, steps)
	repath -= dt
	if repath <= 0:
		repath = 0.18
		var space = world.get_world_3d().direct_space_state
		approach_off_grid = spirit.position.distance_to(player.position) < 1.65 and assets.clear_segment(space,spirit.position,player.position,player.get_rid())
		var start = branches.graph.get_closest_point(spirit.position)
		var goal_id = branches.graph.get_closest_point(player.position)
		route = Array(branches.graph.get_point_path(start,goal_id))
		if route.size() > 1 and spirit.position.distance_to(route[0]) < 0.7:
			route.pop_front()
	if approach_off_grid:
		var next = spirit.position.move_toward(player.position,dt*(1.35+0.24*cycle))
		if assets.clear_segment(world.get_world_3d().direct_space_state,spirit.position,next,player.get_rid()):
			spirit.position = next
	elif route.size() > 0:
		var goal: Vector3 = route[0]
		spirit.position = spirit.position.move_toward(goal, dt * (1.35 + 0.24 * cycle))
		if spirit.position == goal:
			route.pop_front()
	if spirit.position.distance_to(player.position) < 0.68:
		captured = true
		finish("She found you.")


func _physics_process(dt):
	if ended:
		return
	var axis = Input.get_vector("walk_left","walk_right","walk_forward","walk_back")
	var running = !axis.is_zero_approx() and Input.is_action_pressed("sprint") and !exhausted
	if running:
		stamina = maxf(0.0,stamina-dt/4.0)
		if stamina < 0.000001:
			stamina = 0
			exhausted = true
	else:
		stamina = minf(1.0,stamina+dt/6.0)
		if stamina > 0.2500001:
			exhausted = false
	sprint_bar.value = stamina
	player.velocity = player.basis * Vector3(axis.x,0,axis.y) * (4.5 if running else 3.0)
	player.move_and_slide()
	player.position.y = branches.elevation(player.position)
	var moving = player.get_position_delta().length() > 0.001
	if moving:
		bob_phase += TAU*(2.6 if running else 2.0)*dt
	var bob = sin(bob_phase)*(0.06 if running else 0.04) if moving else 0.0
	cam.position.y = move_toward(cam.position.y,1.55+bob,dt*1.1)
	hold -= dt
	var previous_spirit: Vector3 = spirit.position
	if stage == 4:
		charge -= dt
		timer -= dt
		if charge <= 0:
			if spare:
				spare = false
				charge = 45
				cue(500)
			else:
				finish("Both cells drained.")
				return
		if timer <= 0:
			dark = !dark
			if dark:
				cycle += 1
			timer = 2.0 + cycle * 0.55 if dark else 6.0
			cue(80 if dark else 280)
		if dark:
			hunt(dt)
			if ended:
				return
		else:
			var delta = player.position - spirit.position
			spirit.rotation.y = atan2(delta.x, delta.z)
	animator.tick(dt,stage,dark,cam,openings,player)
	ghost_model.sync(animator,cam,spirit.position-previous_spirit,stage,dark)
	update_lighting()
	sprint_bar.visible = !dark
	for k in RELICS:
		if stage == 4 and points.has(k) and points[k].distance_to(player.position)<0.62:
			disturb(k)
			break
	target = focus.update(cam,player,stage,dark)
	hud.text = [
		"DELIVERY    /    Read the note",
		"“Leave the pizza on the couch.”",
		"Find the torch",
		"Find the battery",
		"Reach the kitchen back door   •   Avoid red objects"
	][stage]
	if stage == 4:
		hud.text += "\nCELL %d   /   %ds" % [1 if spare else 2, ceili(charge)]
	hint.text = (
		"E   /   " + ["Read note", "Place pizza", "Take torch", "Install cell", "Escape"][stage]
		if target != ""
		else ""
	)
	if RELICS.has(target):
		hint.text = "E   /   Touch " + RELICS[target]
	if hold > 0 and target == "":
		hint.text = notice
	if dark:
		hud.text = ""
		hint.text = ""

func disturb(k):
	if disturbed.has(k):
		return
	if -spirit.position.z >= 16 + 8*disturbed.size():
		spirit.position.z -= 8
	disturbed.append(k)
	notice = RELICS[k] + " disturbed. A room unfolds ahead."
	hold = 2.6
	cue(52)
	target = ""
	build()

