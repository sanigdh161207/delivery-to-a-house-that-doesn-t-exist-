extends "res://escape/EscapeHall.gd"

const GROUND = preload("res://layout/Ground.tscn")
const BASEMENT = preload("res://layout/Basement.tscn")
const ATTIC = preload("res://layout/Attic.tscn")
const STAIRS = preload("res://layout/StairCore.tscn")
const LOOP = preload("res://layout/MaskLoop.tscn")
const HouseVisual = preload("res://assets/environment/HouseVisualReset.gd")
const PAPER_PATH = "res://assets/escape/kitchen/psx_prop_newspapers_01.fbx"
const BOTTLES_PATH = "res://assets/escape/kitchen/psx_prop_bottles_01.fbx"
const KEYPAD_PATH = "res://assets/escape/doors/Keypad.glb"
const MASK_SIGHT = preload("res://layout/MaskSight.gdshader")
const CODE := "427"
const STOREY := 3.05
const EXIT_CENTER := Vector3(-2.845,0,-15.15)
const SPAWN := Vector3(0.22,0.01,1.56)
const START_SPIRIT := Vector3(0.28,0.03,-10.62)
const TORCH_ANCHOR := Vector3(-1.15,0.83,-3.19)
const BEDROOM_CENTER := Vector3(4.70,0,-9.43)
const MASK_KEYS := ["artifact_cellar","artifact_attic"]
const BOTTOM := -3.05

var floor_roots: Dictionary = {}
var floor_props: Dictionary = {}
var furnishings := Assets.new()
var finish := HouseVisual.new()
var loop_root: Node3D
var stair_root: Node3D
var infill: Node3D
var front_leaf: Node3D
var infill_body: StaticBody3D
var pizza: Node3D
var torch_prop: Node3D
var torch_glow: OmniLight3D
var loop_panels: Array[Node3D] = []
var loop_blockers: Array[StaticBody3D] = []
var delivered := false
var has_torch := false
var generator_active := false
var mask_unsealed := false
var painting_carried := false
var painting_mounted := false
var wine_unsealed := false
var spare_count := 0
var clue_text := ""
var clue_time := 0.0
var register_points: Dictionary = {}
var artifacts: Dictionary = {}
var keypad_panel := PanelContainer.new()
var keypad_value := Label.new()
var keypad_open := false
var keypad_input := ""
var keypad_message := ""
var torch_lamp := OmniLight3D.new()
var safe_lamp := OmniLight3D.new()
var floor_gravity := 16.0
var mask_sight := ShaderMaterial.new()
var sight_active := false

func _ready() -> void:
	super._ready()
	player.position = SPAWN
	spirit.position = START_SPIRIT
	spirit.back_to(player.position,1.0)
	mask_sight.shader = MASK_SIGHT
	for body in [player,spirit]:
		body.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
		body.floor_snap_length = 0.35
		body.floor_max_angle = deg_to_rad(56)
	_setup_keypad()
	_setup_house_lights()
	_update_light()

func _install_floor(key: String, scene: PackedScene) -> Node3D:
	var root := scene.instantiate() as Node3D
	art.add_child(root)
	floor_roots[key] = root
	var props := Node3D.new()
	props.name = "Furnishings"
	root.add_child(props)
	floor_props[key] = props
	return root

func _build_house() -> void:
	var ground := _install_floor("Ground",GROUND)
	_install_floor("Basement",BASEMENT)
	_install_floor("Attic",ATTIC)
	stair_root = STAIRS.instantiate() as Node3D
	art.add_child(stair_root)
	_build_visual_stair(-0.70,-11.95,-16.05,true)
	_build_visual_stair(0.86,-13.33,-16.28,false)
	loop_root = LOOP.instantiate() as Node3D
	ground.add_child(loop_root)
	loop_root.hide()
	for z in [-5.57,-4.37]:
		var panel: Node3D = _fit(WALL,"SealedHallway",Vector3(1.65,1.05,z),Vector3(1.06,2.1,0.16),PLASTER,PI/2)
		panel.reparent(ground)
		loop_panels.append(panel)
		loop_blockers.append(_box_body(ground,Vector3(1.65,1.05,z),Vector3(0.16,2.1,1.06)))
	_furnish_ground()
	_furnish_basement()
	_furnish_attic()
	_place_artifacts()
	_place_thresholds()

func _build_visual_stair(x: float, start: float, end: float, up: bool) -> void:
	var fit := Node3D.new()
	fit.name = "UpFlightTreads" if up else "DownFlightTreads"
	var stretch := (start-end)/6.0
	fit.rotation.y = -PI/2
	fit.scale = Vector3(stretch,STOREY/3.0,1.18)
	fit.position = Vector3(x,0,start+stretch)
	stair_root.add_child(fit)
	finish.stairs(fit,0,up)

func _place(floor_name: String, prop: String, at: Vector3, axis: int, size: float, yaw:=0.0, solid:=false) -> Node3D:
	return furnishings.place(floor_props[floor_name],prop,at,axis,size,yaw,solid)

func _furnish_ground() -> void:
	var couch := _place("Ground","Worn couch - pizza drop",Vector3(1.05,0,-1.93),Vector3.AXIS_Z,1.64,180,true)
	var collider := couch.find_children("*","StaticBody3D",true,false)[0]
	focus.register("couch",couch,collider)
	register_points["couch"] = Vector3(0.79,0.69,-1.93)
	var rest_y := Assets.surface_y(couch,0.84,-2.04)
	pizza = _place("Ground","Pizza box",Vector3(0.84,rest_y+0.006 if is_finite(rest_y) else 0.48,-2.04),Vector3.AXIS_X,0.35,70)
	pizza.hide()
	_place("Ground","Nightstand",Vector3(-1.06,0,-3.18),Vector3.AXIS_Y,0.81,90,true)
	torch_prop = _place("Ground","Flashlight - retro",TORCH_ANCHOR,Vector3.AXIS_Z,0.084,65)
	_prop_target("torch",torch_prop,TORCH_ANCHOR+Vector3.UP*.05,Vector3(.30,.18,.30))
	torch_glow = OmniLight3D.new()
	torch_glow.position = TORCH_ANCHOR + Vector3(0,0.12,0.15)
	torch_glow.light_color = Color("ffd167")
	torch_glow.light_energy = 0.9
	torch_glow.omni_range = 1.75
	floor_roots["Ground"].add_child(torch_glow)
	torch_glow.hide()
	_place("Ground","Armchair",Vector3(-6.52,0,-5.0),Vector3.AXIS_X,0.94,-32,true)
	_place("Ground","Couch backup",Vector3(-7.05,0,-7.33),Vector3.AXIS_X,1.85,90,true)
	_place("Ground","Coffee table",Vector3(-4.85,0,-6.43),Vector3.AXIS_Y,.43,0,true)
	_place("Ground","Rug",Vector3(-4.91,.015,-6.45),Vector3.AXIS_X,3.32)
	_place("Ground","Floor lamp",Vector3(-6.99,0,-8.55),Vector3.AXIS_Y,1.55)
	_place("Ground","Rusty fridge",Vector3(-6.92,0,-14.36),Vector3.AXIS_Y,1.82,0,true)
	_place("Ground","Oven",Vector3(-5.76,0,-14.59),Vector3.AXIS_Y,.91,0,true)
	_place("Ground","Kitchen sink",Vector3(-7.06,0,-12.08),Vector3.AXIS_Y,1.12,90,true)
	_place("Ground","Dining table",Vector3(-4.72,0,-12.25),Vector3.AXIS_Y,.74,90,true)
	_place("Ground","Dining chair",Vector3(-4.86,0,-11.15),Vector3.AXIS_Y,.91,0,true)
	_place("Ground","Plate",Vector3(-4.76,.744,-12.22),Vector3.AXIS_X,.24)
	_imported("Ground",BOTTLES_PATH,"KitchenBottles",Vector3(-4.50,.865,-12.34),Vector3(.18,.23,.2))
	_place("Ground","Bathtub",Vector3(5.31,0,-13.71),Vector3.AXIS_Z,1.65,0,true)
	_place("Ground","Washbasin",Vector3(2.72,0,-14.67),Vector3.AXIS_Y,.87,0,true)
	_place("Ground","Toilet",Vector3(3.87,0,-14.63),Vector3.AXIS_Y,.72,0,true)
	var cabinet := _place("Ground","Mirror",Vector3(2.86,1.18,-15.02),Vector3.AXIS_Y,.53)
	_prop_target("cabinet",cabinet,Vector3(2.86,1.51,-14.9),Vector3(.5,.52,.17))
	_place("Ground","Double bed",Vector3(5.35,0,-10.65),Vector3.AXIS_X,1.65,0,true)
	_place("Ground","Wardrobe",Vector3(6.93,0,-10.64),Vector3.AXIS_Y,1.9,180,true)
	_place("Ground","Nightstand",Vector3(3.98,0,-11.25),Vector3.AXIS_Y,.61,0,true)
	_place("Ground","Ceiling light",Vector3(.02,2.18,-6.86),Vector3.AXIS_Y,.38)
	var mount := _place("Ground","Family photo frame - replace insert",Vector3(1.505,1.22,-10.63),Vector3.AXIS_Y,.57,-90)
	_prop_target("mount",mount,Vector3(1.44,1.52,-10.63),Vector3(.16,.63,.61))
	_label(floor_props["Ground"],"LIVING",Vector3(-1.39,2.22,-7.91),PI/2)
	_label(floor_props["Ground"],"KITCHEN",Vector3(-1.39,2.22,-12.05),PI/2)
	_label(floor_props["Ground"],"BATHROOM",Vector3(1.54,2.24,-12.78),-PI/2)
	_label(floor_props["Ground"],"MASTER BEDROOM",Vector3(1.54,2.24,-9.28),-PI/2)
	_label(floor_props["Ground"],"ATTIC",Vector3(-.72,2.23,-12.0))
	_label(floor_props["Ground"],"CELLAR",Vector3(.80,2.23,-12.0))

func _furnish_basement() -> void:
	_place("Basement","Barrel - recolor to rusty steel",Vector3(-6.27,BOTTOM,-22.33),Vector3.AXIS_Y,1.05,0,true)
	_place("Basement","Barrel - recolor to rusty steel",Vector3(-6.29,BOTTOM,-18.06),Vector3.AXIS_Y,1.18,0,true)
	_place("Basement","Loose pipe",Vector3(-5.44,BOTTOM,-17.41),Vector3.AXIS_Z,1.16,42)
	var fuse := _place("Basement","Storage drawers",Vector3(-2.07,BOTTOM+.95,-22.99),Vector3.AXIS_Y,.46)
	_prop_target("fuse",fuse,Vector3(-2.07,BOTTOM+1.19,-22.79),Vector3(.54,.48,.35))
	_place("Basement","Large storage shelf",Vector3(3.73,BOTTOM,-22.87),Vector3.AXIS_Y,1.66,0,true)
	_place("Basement","Broken shelf",Vector3(4.14,BOTTOM,-19.78),Vector3.AXIS_Y,1.58,-90,true)
	_place("Basement","Cardboard box group",Vector3(-.48,BOTTOM,-17.83),Vector3.AXIS_Y,.83,0,true)
	var generator := _place("Basement","Electric generator - hatch not included",Vector3(3.91,BOTTOM,-24.21),Vector3.AXIS_Y,.82,0,true)
	_prop_target("generator",generator,Vector3(3.91,BOTTOM+.93,-24.08),Vector3(.72,.43,.46))
	_battery("Basement",Vector3(2.94,BOTTOM,-17.24),"battery_cellar")
	_label(floor_props["Basement"],"UTILITY",Vector3(-1.24,BOTTOM+2.15,-20.88),PI/2)
	_label(floor_props["Basement"],"GENERATOR",Vector3(2.17,BOTTOM+2.17,-23.22))

func _furnish_attic() -> void:
	_place("Attic","Broken shelf",Vector3(-5.92,STOREY,-10.84),Vector3.AXIS_Y,1.65,90,true)
	_place("Attic","Large storage shelf",Vector3(-4.94,STOREY,-9.65),Vector3.AXIS_Y,1.65,90,true)
	_place("Attic","Large storage shelf",Vector3(-3.68,STOREY,-11.00),Vector3.AXIS_Y,1.53,90,true)
	_place("Attic","Broken shelf",Vector3(-4.13,STOREY,-7.42),Vector3.AXIS_Y,1.47,0,true)
	_place("Attic","Storage trunk - closed",Vector3(-2.40,STOREY,-7.54),Vector3.AXIS_X,1.18,7,true)
	_place("Attic","Cardboard box group",Vector3(-.95,STOREY,-6.07),Vector3.AXIS_Y,.76,0,true)
	var trunk := _place("Attic","Storage trunk - open",Vector3(.82,STOREY,-4.72),Vector3.AXIS_X,.85,0,true)
	var trunk_size: Vector3 = trunk.get_meta("size")
	var playbill := Vector3(.86,STOREY+trunk_size.y+.014,-4.72-trunk_size.z*.39)
	var papers := _imported("Attic",PAPER_PATH,"TornPlaybill",playbill,Vector3(.32,.05,.27))
	if papers:
		_prop_target("playbill",papers,playbill+Vector3.UP*.05,Vector3(.42,.21,.41))
	else:
		var packet := _place("Attic","Book stack",playbill,Vector3.AXIS_X,.31)
		_prop_target("playbill",packet,playbill+Vector3.UP*.08,Vector3(.43,.26,.41))
	_place("Attic","Storage drawers",Vector3(5.31,STOREY,-7.52),Vector3.AXIS_Y,.68,0,true)
	_place("Attic","Cardboard box group",Vector3(5.79,STOREY,-11.03),Vector3.AXIS_Y,.78,0,true)
	_battery("Attic",Vector3(2.53,STOREY,-7.40),"battery_attic")
	_label(floor_props["Attic"],"RAFTERS",Vector3(-1.37,STOREY+2.19,-9.24),PI/2)
	_label(floor_props["Attic"],"SECRET ROOM",Vector3(1.54,STOREY+2.19,-9.24),-PI/2)

func _imported(floor_name: String, path: String, title: String, center: Vector3, size: Vector3) -> Node3D:
	if !ResourceLoader.exists(path):
		return null
	var model := _fit(load(path),title,center,size)
	model.reparent(floor_props[floor_name])
	return model

func _battery(floor_name: String, at: Vector3, key: String) -> void:
	_place(floor_name,"Nightstand",at,Vector3.AXIS_Y,.62,0,true)
	var battery := _place(floor_name,"Battery",at+Vector3.UP*.63,Vector3.AXIS_Y,.10)
	_prop_target(key,battery,at+Vector3.UP*.69,Vector3(.24,.22,.22))

func _place_artifacts() -> void:
	var mask_index := randi_range(0,1)
	var alternate := "painting" if randi_range(0,1) == 0 else "wine"
	var locations := [Vector3(3.77,BOTTOM,-18.54),Vector3(2.61,STOREY,-11.37)]
	for index in 2:
		var floor_name := "Basement" if index == 0 else "Attic"
		var key: String = MASK_KEYS[index]
		var position: Vector3 = locations[index]
		var kind := "mask" if index == mask_index else alternate
		artifacts[key] = kind
		var box := _place(floor_name,"Storage trunk - closed",position,Vector3.AXIS_X,.72,0,true)
		_prop_target(key,box,position+Vector3.UP*.46,Vector3(.74,.3,.62))

func _label(parent: Node3D,value: String,at: Vector3,yaw:=0.0) -> void:
	var sign := Label3D.new()
	sign.text = value
	sign.font_size = 42
	sign.pixel_size = .0028
	sign.outline_size = 5
	sign.modulate = Color("ede1bf")
	sign.position = at
	sign.rotation.y = yaw
	parent.add_child(sign)

func _prop_target(key: String,model: Node3D,center: Vector3,size: Vector3) -> void:
	_target(key,model,center,size)
	register_points[key] = center

func _place_thresholds() -> void:
	var ground := floor_props["Ground"] as Node3D
	var entrance_frame := FRAME.instantiate() as Node3D
	ground.add_child(entrance_frame)
	entrance_frame.rotation.y = PI
	front_leaf = DOOR.instantiate() as Node3D
	front_leaf.position = Vector3(-.48,0,-.012)
	front_leaf.rotation.y = PI/2
	ground.add_child(front_leaf)
	_filter(front_leaf)
	finish.front_wall(ground,Vector3.ZERO)
	infill = ground.get_node("FrontDoorInfill")
	infill.scale.z = .16
	infill.hide()
	infill_body = _box_body(ground,Vector3(0,1.24,0),Vector3(1.02,2.48,.15))
	infill_body.collision_layer = 0
	var frame := FRAME.instantiate() as Node3D
	frame.position = EXIT_CENTER
	ground.add_child(frame)
	_filter(frame)
	door = DOOR.instantiate() as Node3D
	door.position = EXIT_CENTER+Vector3(-.48,0,.018)
	ground.add_child(door)
	_filter(door)
	door_body = _box_body(door,Vector3(.48,1.04,0),Vector3(.96,2.08,.10))
	focus.register("exit",door,door_body)
	register_points["exit"] = EXIT_CENTER+Vector3(0,1.35,.08)
	var keypad_at := EXIT_CENTER+Vector3(.83,1.35,.132)
	var keypad := _imported("Ground",KEYPAD_PATH,"ExitKeypad",keypad_at,Vector3(.17,.27,.09))
	if keypad:
		_prop_target("keypad",keypad,keypad_at+Vector3.FORWARD*(-.06),Vector3(.25,.28,.2))
	_label(ground,"EXIT",EXIT_CENTER+Vector3(0,2.29,.13))

func _setup_house_lights() -> void:
	torch_lamp.position = Vector3(.17,2.18,-1.33)
	torch_lamp.light_color = Color("ffd8a5")
	torch_lamp.light_energy = 1.8
	torch_lamp.omni_range = 6.0
	add_child(torch_lamp)
	safe_lamp.position = BEDROOM_CENTER+Vector3.UP*1.72
	safe_lamp.light_energy = .85
	safe_lamp.light_color = Color("d7ab68")
	safe_lamp.omni_range = 3.4
	add_child(safe_lamp)
	safe_lamp.hide()
	beam.light_energy = 4.2
	low_light.light_energy = .11

func _setup_keypad() -> void:
	keypad_panel.position = Vector2(199,118)
	keypad_panel.size = Vector2(242,104)
	keypad_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keypad_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keypad_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	keypad_value.add_theme_font_size_override("font_size",16)
	keypad_panel.add_child(keypad_value)
	hud.add_child(keypad_panel)
	keypad_panel.hide()

func _input(event: InputEvent) -> void:
	if keypad_open and event is InputEventKey and event.pressed and !event.echo:
		if event.keycode == KEY_ESCAPE or event.is_action_pressed("interact"):
			_hide_keypad()
			return
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if keypad_input == CODE:
				_hide_keypad()
				_open_exit()
			else:
				keypad_message = "Code rejected"
				keypad_input = ""
				_draw_keypad()
			return
		if event.keycode == KEY_BACKSPACE:
			keypad_input = keypad_input.left(-1)
			_draw_keypad()
			return
		var digit := -1
		if event.keycode >= KEY_0 and event.keycode <= KEY_9:
			digit = event.keycode-KEY_0
		elif event.keycode >= KEY_KP_0 and event.keycode <= KEY_KP_9:
			digit = event.keycode-KEY_KP_0
		if digit >= 0 and keypad_input.length()<3:
			keypad_message = ""
			keypad_input += str(digit)
			_draw_keypad()
		return
	super._input(event)

func _draw_keypad() -> void:
	keypad_value.text = "%s\n%s\nEnter to unlock   /   Esc to leave" % [
		"DOOR KEYPAD" if keypad_message.is_empty() else keypad_message,
		keypad_input + "·".repeat(3-keypad_input.length()),
	]

func _hide_keypad() -> void:
	keypad_open = false
	keypad_panel.hide()

func _open_exit() -> void:
	if door_open:
		return
	door_open = true
	var tween := create_tween()
	tween.tween_property(door,"rotation:y",-PI*.53,.36).set_trans(Tween.TRANS_CUBIC)
	tween.finished.connect(func(): door_body.collision_layer = 0)
	_feedback("Back door unlocked.")

func _consume(key: String) -> void:
	var area := targets.get(key) as Area3D
	if area:
		area.collision_layer = 0
	focus.select("")

func _feedback(message: String) -> void:
	clue_text = message
	clue_time = 3.7

func _interact(key: String) -> void:
	match key:
		"couch":
			if delivered:
				return
			delivered = true
			pizza.show()
			front_leaf.hide()
			infill.show()
			infill_body.collision_layer = 1
			torch_glow.show()
			_feedback("The door vanished. Take the yellow torch.")
			_update_light()
		"torch":
			if !delivered or has_torch:
				return
			has_torch = true
			remaining = torch_on_seconds
			_consume(key)
			torch_prop.hide()
			torch_glow.hide()
			_update_light()
		"generator":
			generator_active = true
			safe_lamp.visible = !blackout
			_consume(key)
			_feedback("Generator online. The master bedroom is protected.")
		"fuse": _feedback("A delivery ticket is taped to the fuse box. First digit: 4.")
		"playbill": _feedback("The torn playbill gives the second digit: 2.")
		"cabinet": _feedback("Someone scratched the final digit into the cabinet: 7.")
		"battery_attic","battery_cellar":
			spare_count += 1
			_consume(key)
			(targets[key] as Area3D).get_parent().hide()
			_feedback("A spare cell will extend the next light cycle.")
		"artifact_cellar","artifact_attic":
			_consume(key)
			match artifacts[key]:
				"mask":
					mask_unsealed = true
					loop_root.show()
					for panel in loop_panels:
						panel.hide()
					for blocker in loop_blockers:
						blocker.collision_layer = 0
					_set_loop_route(true)
					_feedback("The Pallid Mask is unsealed. The hallway has changed.")
				"painting":
					painting_carried = true
					_feedback("Family painting found. Return it to the hallway mount.")
				"wine":
					wine_unsealed = true
					_feedback("The seal is broken. The house moves faster now.")
		"mount":
			if painting_carried and !painting_mounted:
				painting_mounted = true
				_feedback("Painting returned. The entity is more aggressive.")
		"keypad","exit":
			if delivered and !door_open:
				keypad_input = ""
				keypad_message = ""
				keypad_open = true
				keypad_panel.show()
				_draw_keypad()

func _update_light() -> void:
	super._update_light()
	beam.visible = has_torch and !blackout
	if !has_torch:
		main_env.ambient_light_energy = .43 if !delivered else .26
	hands.visible = has_torch and !blackout
	torch_lamp.visible = !delivered
	safe_lamp.visible = generator_active and !blackout
	if blackout:
		_hide_keypad()

func _cycle(dt: float) -> void:
	if !has_torch:
		return
	var previous := blackout
	super._cycle(dt)
	if previous and !blackout and spare_count > 0:
		spare_count -= 1
		remaining += 2.5

func _move_player(dt: float) -> void:
	var axis := Input.get_vector("walk_left","walk_right","walk_forward","walk_back") if !keypad_open else Vector2.ZERO
	if blackout and mask_unsealed:
		axis = -axis
	var sprinting := !axis.is_zero_approx() and Input.is_action_pressed("sprint") and !exhausted
	stamina = clampf(stamina+(-dt/4.0 if sprinting else dt/6.0),0,1)
	if stamina <= .00001:
		exhausted = true
	elif stamina > .2500001:
		exhausted = false
	sprint_bar.value = stamina
	var walk_speed := (4.5 if sprinting else 3.0) * (1.25 if wine_unsealed else 1.0)
	var horizontal := player.basis*Vector3(axis.x,0,axis.y)*walk_speed
	_ground_move(player,horizontal,dt)
	var moving := Vector2(player.get_position_delta().x,player.get_position_delta().z).length_squared() > .000001
	if moving:
		bob_phase += TAU*(2.52 if sprinting else 2.0)*dt
	camera.position.y = move_toward(camera.position.y,1.55+(sin(bob_phase)*.037 if moving else 0.0),dt*1.1)

func _ground_move(body: CharacterBody3D,horizontal: Vector3,dt: float) -> void:
	var vertical := -.4 if body.is_on_floor() else body.velocity.y-floor_gravity*dt
	body.velocity = Vector3(horizontal.x,vertical,horizontal.z)
	body.move_and_slide()

func _inside_safe(at: Vector3) -> bool:
	return generator_active and absf(at.y)<.45 and at.x > 1.73 and at.x < 7.51 and at.z < -6.85 and at.z > -12.1

func _move_ghost(dt: float) -> void:
	if !delivered:
		return
	var origin := spirit.position
	if blackout:
		var goal := Vector3(.68,0,-9.29) if _inside_safe(player.position) else player.position
		var target := _route_target(goal)
		var heading := target-origin
		heading.y = 0
		spirit.face(heading,dt,11)
		var speed := 2.05 + (.34 if generator_active else 0.0) + (.50 if wine_unsealed else 0.0) + (.22 if painting_mounted else 0.0)
		_ground_move(spirit,heading.normalized()*minf(speed,heading.length()/dt),dt)
		if _contact(spirit,player) and !_inside_safe(player.position):
			_capture()
		if origin.distance_squared_to(spirit.position) > .00001:
			next_step -= dt
			if next_step <= 0 and step_audio.stream:
				next_step = .44
				step_audio.play()
	else:
		spirit.back_to(player.position,dt)
		var retreat := Vector3(0,0,-1)
		var away := (origin-player.position).normalized()
		var strolling := has_torch and absf(origin.y)<.08 and absf(origin.x)<.85 and origin.z > -11.7 and away.dot(retreat) > .75 and _clear(origin,origin+retreat*.5)
		spirit.switch(Ghost.State.WALK_AWAY if strolling else Ghost.State.BACK_IDLE)
		_ground_move(spirit,retreat*.32 if strolling else Vector3.ZERO,dt)

func _mask_outline() -> void:
	var show_sight := mask_unsealed and blackout and !capture_started and spirit.position.distance_to(player.position)<7
	if sight_active == show_sight:
		return
	sight_active = show_sight
	for mesh in spirit.rig.find_children("*","MeshInstance3D",true,false):
		mesh.material_overlay = mask_sight if sight_active else null

func _setup_route() -> void:
	probe.radius = .254
	var nodes: Array[Vector3] = [
		Vector3(0,0,-1.6),Vector3(0,0,-4.38),Vector3(0,0,-5.57),Vector3(0,0,-7.90),
		Vector3(.55,0,-9.28),Vector3(-.2,0,-11.9),Vector3(-2.42,0,-12.06),Vector3(-3.81,0,-12.82),
		Vector3(-2.84,0,-14.46),Vector3(-3.12,0,-10.05),Vector3(-3.12,0,-8.88),Vector3(-2.46,0,-7.9),
		Vector3(2.47,0,-9.28),Vector3(3.25,0,-9.28),Vector3(.86,0,-12.78),Vector3(2.31,0,-12.78),
		Vector3(4.06,0,-13.31),Vector3(-.70,0,-12.06),Vector3(-.70,1.52,-14.18),Vector3(-.70,STOREY,-16.35),
		Vector3(-.70,STOREY,-16.89),Vector3(.86,STOREY,-16.88),Vector3(.86,STOREY,-13.15),Vector3(.7,STOREY,-10.9),
		Vector3(.35,STOREY,-9.23),Vector3(-2.13,STOREY,-9.24),Vector3(-3.03,STOREY,-9.10),Vector3(-5.22,STOREY,-8.30),
		Vector3(2.46,STOREY,-9.24),Vector3(3.93,STOREY,-9.24),Vector3(.1,STOREY,-5.15),Vector3(.86,0,-13.23),
		Vector3(.86,-1.53,-14.81),Vector3(.86,BOTTOM,-16.37),Vector3(.84,BOTTOM,-17.04),Vector3(.84,BOTTOM,-19.63),
		Vector3(.24,BOTTOM,-20.88),Vector3(-2.16,BOTTOM,-20.88),Vector3(-4.5,BOTTOM,-20.88),
		Vector3(2.16,BOTTOM,-22.15),Vector3(2.16,BOTTOM,-23.91),Vector3(3.38,BOTTOM,-24.12),
		Vector3(3.2,BOTTOM,-18.34),Vector3(2.28,0,-5.62),Vector3(6.47,0,-5.62),
		Vector3(6.47,0,-4.43),Vector3(2.3,0,-4.43)
	]
	for i in nodes.size():
		nav.add_point(i,nodes[i])
	for edge in [
		[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,7],[7,8],[6,9],[9,10],[10,11],[11,3],
		[4,12],[12,13],[5,14],[14,15],[15,16],[5,17],[17,18],[18,19],[19,20],[20,21],[21,22],[22,23],
		[23,24],[24,25],[25,26],[26,27],[24,28],[28,29],[24,30],
		[14,31],[31,32],[32,33],[33,34],[34,35],[35,36],[36,37],[37,38],[36,39],[39,40],[40,41],[35,42],
		[2,43],[43,44],[44,45],[45,46],[46,1]
	]:
		nav.connect_points(edge[0],edge[1])
	_set_loop_route(false)

func _set_loop_route(opened: bool) -> void:
	for point in range(43,47):
		nav.set_point_disabled(point,!opened)

func _route_target(goal: Vector3) -> Vector3:
	if absf(spirit.position.y-goal.y)<.18 and _clear(spirit.position,goal):
		return goal
	var start := _reachable(spirit.position)
	var end := _reachable(goal)
	if start < 0 or end < 0:
		return spirit.position
	var route := nav.get_point_path(start,end)
	if route.size() > 1 and route[0].distance_to(spirit.position)<.29:
		return route[1]
	for index in range(route.size()-1,-1,-1):
		if _clear(spirit.position,route[index]):
			return route[index]
	return spirit.position

func _reachable(from: Vector3) -> int:
	var best := -1
	var distance := INF
	for index in nav.get_point_ids():
		if nav.is_point_disabled(index):
			continue
		var where := nav.get_point_position(index)
		var candidate := where.distance_squared_to(from)
		if absf(where.y-from.y)<1.65 and candidate < distance and _clear(from,where):
			best = index
			distance = candidate
	return best

func _physics_process(dt: float) -> void:
	if capture_started or ended:
		return
	_cycle(dt)
	_move_player(dt)
	if door_open and player.position.z < -16 and absf(player.position.x-EXIT_CENTER.x)<1.1 and absf(player.position.y)<.25:
		_escape()
		return
	if blackout and _contact(player,spirit) and !_inside_safe(player.position):
		_capture()
		return
	_move_ghost(dt)
	_mask_outline()
	if blackout or capture_started:
		return
	clue_time = maxf(0.0,clue_time-dt)
	var target := _aim()
	if (target == "couch" and delivered) or (target == "torch" and !delivered):
		target = ""
	focus.select(target)
	objective.visible = true
	objective.text = "Leave the pizza on the couch" if !delivered else ("Take the yellow torch" if !has_torch else "Find the code for the back exit")
	if _inside_safe(player.position):
		objective.text = "Master bedroom   /   Protected"
	hint.visible = !keypad_open and (!target.is_empty() or clue_time>0)
	hint.text = clue_text if clue_time>0 else ""
	if !target.is_empty() and clue_time <= 0:
		var prompt := {
			"torch":"Take the torch", "couch":"Leave the pizza", "generator":"Unseal the generator",
			"cabinet":"Check the medicine cabinet", "fuse":"Read the delivery ticket", "playbill":"Read the torn playbill",
			"artifact_cellar":"Unseal artifact", "artifact_attic":"Unseal artifact", "mount":"Check the painting mount",
			"battery_attic":"Take spare cell", "battery_cellar":"Take spare cell", "exit":"Enter the keypad code", "keypad":"Use the keypad",
		}
		hint.text = "E   " + prompt.get(target,"")
	status.hide()
	cut_bar.hide()
