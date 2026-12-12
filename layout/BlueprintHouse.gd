extends "res://escape/EscapeHall.gd"

const GROUND = preload("res://layout/Ground.tscn")
const BASEMENT = preload("res://layout/Basement.tscn")
const ATTIC = preload("res://layout/Attic.tscn")
const STAIRS = preload("res://layout/StairCore.tscn")
@export_group("Stalking")
@export_range(18,120) var face_cooldown := 42.0
var stalker := preload("res://layout/Stalker.gd").new()
const HouseVisual = preload("res://assets/environment/HouseVisualReset.gd")
const BOTTLES_PATH = "res://assets/escape/kitchen/psx_prop_bottles_01.fbx"
const KEYPAD_PATH = "res://assets/escape/doors/Keypad.glb"
const MASK_SIGHT = preload("res://layout/MaskSight.gdshader")
const DeliveryOpening = preload("res://layout/DeliveryOpening.gd")
const ContainerManager = preload("res://interaction/ContainerManager.gd")
const ContainerInspection = preload("res://interaction/ContainerInspection.gd")
const ArtifactRun = preload("res://layout/ArtifactRun.gd")
const PaintingHaunts = preload("res://layout/PaintingHaunts.gd")
const GhostBehaviour = preload("res://layout/GhostBehaviour.gd")
const DeliveryEnding = preload("res://layout/DeliveryEnding.gd")
const HouseAudio = preload("res://layout/HouseAudio.gd")
const HouseMood = preload("res://layout/HouseMood.gd")
const TorchStatus = preload("res://interaction/TorchStatus.gd")
const Room = ContainerManager.Room
const Seal = ArtifactRun.Seal
const CODE := "427"
const EXIT_INSCRIPTION := "Three things began the end. The order that called you. The play that changed you. The price that brought you here. Return each to its place."
const EXIT_SEQUENCE := "First came the call. Then came the vision. Finally, came the price."
const STOREY := 3.05
const EXIT_CENTER := Vector3(-2.845,0,-15.15)
const SPAWN := Vector3(0.22,0.01,1.56)
const START_SPIRIT := Vector3(0.28,0.03,-10.62)
const TORCH_ANCHOR := Vector3(-1.15,0.83,-3.19)
const BATHROOM_WARD_LAYER := 5
const BATHROOM_DOOR_POINT := 15
const BATHROOM_INSIDE_POINT := 16
const GHOST_CHASE_SPEED := 3.45
const GHOST_RETREAT_SPEED := .32
const GHOST_STALK_SPEED := 1.05
const TORCH_ENERGY := 4.2
const AMBER := Color("eed08f")
const PAINTING_LIGHT_PENALTY := 1.25
const BOTTOM := -3.05
const GLIMPSE_HEADERS := {
	"Ground": ["HallLeftHeader0","HallLeftHeader1","HallRightHeader0","HallRightHeader1"],
	"Attic": ["RaftersJoinHeader0","SecretJoinHeader0"],
	"Basement": ["CellarPartitionHeader0","CellarPartitionHeader1"],
}

@export_group("Delivery opening audio")
@export var house_power_cut_sample: AudioStream
@export var distant_entity_sample: AudioStream
@export var torch_failure_sample: AudioStream
@export_group("Generator audio")
@export var generator_start_sample: AudioStream
@export_group("Family Painting audio")
@export var painting_noise_samples: Array[AudioStream] = []

@onready var audio_cues: HouseAudio = $AudioCues

var floor_roots: Dictionary = {}
var floor_props: Dictionary = {}
var furnishings := Assets.new()
var finish := HouseVisual.new()
var stair_root: Node3D
var infill: Node3D
var front_leaf: Node3D
var infill_body: StaticBody3D
var pizza: Node3D
var torch_prop: Node3D
var torch_glow: OmniLight3D
var opening := DeliveryOpening.new()
var delivered: bool:
	get: return opening.phase != DeliveryOpening.Phase.BEFORE_DELIVERY
var opening_audio := AudioStreamPlayer.new()
var distant_entity_audio := AudioStreamPlayer3D.new()
var has_torch := false
var artifacts := ArtifactRun.new()
var behaviour := GhostBehaviour.new()
var stalk_goal := Vector3.ZERO
var stalk_repath_left := 0.0
var light_return_glimpse := 0.0
var flicker_left := 0.0
var painting_silence := 0.0
var haunts := PaintingHaunts.new()
var painting_frame: Node3D
var haunt_audio := AudioStreamPlayer3D.new()
var apparition: Node3D
var apparition_near_limit := 0.0
var silhouette := StandardMaterial3D.new()
var haunt_visual_left := 0.0
var haunting_scare := false
var spare_count := 0
var clue_text := ""
var clue_time := 0.0
var register_points: Dictionary = {}
var containers := ContainerManager.new()
var inspection := ContainerInspection.new()
var ending := DeliveryEnding.new()
var mood := HouseMood.new()
var torch_status := TorchStatus.new()
var lit_cycle_duration := 6.0
var keypad_panel := PanelContainer.new()
var keypad_title := Label.new()
var keypad_value := Label.new()
var keypad_open := false
var keypad_input := ""
var keypad_message := ""
var torch_lamp := OmniLight3D.new()
var safe_lamp := OmniLight3D.new()
var bathroom_zone: CollisionShape3D
var bathroom_ward: StaticBody3D
var bathroom_guard_post: Marker3D
var bathroom_power_sign: Label3D
var bathroom_bounds: AABB
var ward_clearance: AABB
var ghost_leaving_bathroom := false
var generator_audio := AudioStreamPlayer3D.new()
var floor_gravity := 16.0
var mask_sight := ShaderMaterial.new()
var sight_active := false

func _ready() -> void:
	if ResourceLoader.exists("res://assets/ghost/model/wretch_textured.glb"):
		spirit.model_scene = load("res://assets/ghost/model/Wretch.tscn")
		spirit.model_scale = 1.0
	super._ready()
	player.position = SPAWN
	spirit.position = START_SPIRIT
	spirit.back_to(player.position,1.0)
	spirit.rig.hide()
	mask_sight.shader = MASK_SIGHT
	silhouette.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silhouette.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silhouette.albedo_color = Color(.09,.103,.14,.77)
	for body in [player,spirit]:
		body.motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
		body.floor_snap_length = 0.35
		body.floor_max_angle = deg_to_rad(56)
	_setup_keypad()
	var reading_area := CenterContainer.new()
	hud.add_child(reading_area)
	reading_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reading_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reading_area.add_child(inspection)
	hud.add_child(ending)
	_setup_house_lights()
	add_child(mood)
	mood.install(hud,main_env)
	hud.add_child(torch_status)
	_setup_hud_polish()
	if audio_cues.entity_footsteps:
		step_audio.stream = audio_cues.entity_footsteps
	stalker.install(self)
	audio_cues.power_at(torch_lamp.global_position)
	add_child(opening_audio)
	add_child(distant_entity_audio)
	distant_entity_audio.unit_size = 4.5
	distant_entity_audio.max_distance = 24.0
	add_child(haunt_audio)
	haunt_audio.unit_size = 3.4
	haunt_audio.max_distance = 13.0
	opening.warning_started.connect(_opening_warning)
	opening.failure_started.connect(_opening_failure)
	opening.torch_restored.connect(_opening_recovery)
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
	bathroom_zone = ground.get_node("BathroomSafeZone/Bounds")
	bathroom_ward = ground.get_node("BathroomWard")
	bathroom_guard_post = ground.get_node("BathroomGuardPost")
	bathroom_power_sign = ground.get_node("BathroomPowerSign")
	var room_size := (bathroom_zone.shape as BoxShape3D).size
	bathroom_bounds = AABB(-room_size*.5,room_size)
	_install_floor("Basement",BASEMENT)
	_install_floor("Attic",ATTIC)
	stair_root = STAIRS.instantiate() as Node3D
	art.add_child(stair_root)
	_build_visual_stair(-0.70,-11.95,-16.05,true)
	_build_visual_stair(0.86,-13.33,-16.28,false)
	_furnish_ground()
	_furnish_basement()
	_furnish_attic()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	containers.populate(rng)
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
	var couch_at := Vector3(-2.02,0,-5.10)
	var couch := _place("Ground","Worn couch - pizza drop",couch_at,Vector3.AXIS_Z,1.64,180,true)
	var collider := couch.find_children("*","StaticBody3D",true,false)[0]
	focus.register("couch",couch,collider)
	register_points["couch"] = couch_at + Vector3(-.26,.69,0)
	var rest := couch_at + Vector3(-.21,0,-.11)
	var rest_y := Assets.surface_y(couch,rest.x,rest.z)
	rest.y = rest_y+0.006 if is_finite(rest_y) else .48
	pizza = _place("Ground","Pizza box",rest,Vector3.AXIS_X,.35,70)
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
	var cupboard_at := Vector3(-7.08,.39,-10.69)
	var cupboard := _fit(CABINET,"KitchenCupboard",cupboard_at,Vector3(.66,.78,.98))
	cupboard.reparent(floor_props["Ground"])
	focus.register("kitchen_cupboard",cupboard,_box_body(floor_props["Ground"],cupboard_at,Vector3(.66,.78,.98)))
	register_points["kitchen_cupboard"] = cupboard_at
	containers.register("kitchen_cupboard","Kitchen cupboard",Room.KITCHEN)
	_place("Ground","Dining table",Vector3(-4.72,0,-12.25),Vector3.AXIS_Y,.74,90,true)
	_place("Ground","Dining chair",Vector3(-4.86,0,-11.15),Vector3.AXIS_Y,.91,0,true)
	_place("Ground","Plate",Vector3(-4.76,.744,-12.22),Vector3.AXIS_X,.24)
	_imported("Ground",BOTTLES_PATH,"KitchenBottles",Vector3(-4.50,.865,-12.34),Vector3(.18,.23,.2))
	_place("Ground","Bathtub",Vector3(5.31,0,-13.71),Vector3.AXIS_Z,1.65,0,true)
	_place("Ground","Washbasin",Vector3(2.72,0,-14.67),Vector3.AXIS_Y,.87,0,true)
	_place("Ground","Toilet",Vector3(3.87,0,-14.63),Vector3.AXIS_Y,.72,0,true)
	var cabinet := _place("Ground","Mirror",Vector3(2.86,1.18,-15.02),Vector3.AXIS_Y,.53)
	_prop_target("cabinet",cabinet,Vector3(2.86,1.51,-14.9),Vector3(.5,.52,.17))
	containers.register("cabinet","Medicine cabinet",Room.OTHER)
	_place("Ground","Double bed",Vector3(5.35,0,-10.65),Vector3.AXIS_X,1.65,0,true)
	_place_container("Ground","bedroom_wardrobe","Wardrobe",Room.MASTER_BEDROOM,"Wardrobe",Vector3(6.93,0,-10.64),Vector3.AXIS_Y,1.9,180)
	_place_container("Ground","bedroom_table","Bedside table",Room.MASTER_BEDROOM,"Nightstand",Vector3(3.98,0,-11.25),Vector3.AXIS_Y,.61)
	_place_container("Ground","bedroom_drawers","Bedroom drawers",Room.MASTER_BEDROOM,"Storage drawers",Vector3(4.28,0,-7.15),Vector3.AXIS_X,1.12)
	_place("Ground","Ceiling light",Vector3(.02,2.18,-6.86),Vector3.AXIS_Y,.38)
	var mount := Node3D.new()
	mount.name = "PaintingMount"
	floor_props["Ground"].add_child(mount)
	painting_frame = _place("Ground","Family photo frame - replace insert",Vector3(1.505,1.22,-10.63),Vector3.AXIS_Y,.57,-90)
	painting_frame.hide()
	_prop_target("mount",mount,Vector3(1.44,1.52,-10.63),Vector3(.16,.63,.61))
	_label(mount,"THE MARK NEVER FADED",Vector3(1.54,1.08,-10.63),-PI/2)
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
	containers.register("fuse","Fuse-box cabinet",Room.BASEMENT_UTILITY)
	_place_container("Basement","cellar_shelves","Basement storage shelves",Room.BASEMENT_STORAGE,"Large storage shelf",Vector3(3.73,BOTTOM,-22.87),Vector3.AXIS_Y,1.66)
	_place("Basement","Broken shelf",Vector3(4.14,BOTTOM,-19.78),Vector3.AXIS_Y,1.58,-90,true)
	_place_container("Basement","cellar_boxes","Cardboard boxes",Room.BASEMENT_STORAGE,"Cardboard box group",Vector3(-.48,BOTTOM,-17.83),Vector3.AXIS_Y,.83)
	_place_container("Basement","cellar_files","Filing cabinet",Room.BASEMENT_UTILITY,"Storage drawers",Vector3(-3.15,BOTTOM,-18.85),Vector3.AXIS_X,.96)
	_place_container("Basement","artifact_cellar","Cellar trunk",Room.BASEMENT_STORAGE,"Storage trunk - closed",Vector3(3.77,BOTTOM,-18.54),Vector3.AXIS_X,.72)
	var generator := _place("Basement","Electric generator - hatch not included",Vector3(3.91,BOTTOM,-24.21),Vector3.AXIS_Y,.82,0,true)
	_prop_target("generator",generator,Vector3(3.91,BOTTOM+.93,-24.08),Vector3(.72,.43,.46))
	generator_audio.stream = generator_start_sample
	generator_audio.unit_size = 2.0
	generator_audio.max_distance = 10.0
	generator_audio.position.y = .5
	generator.add_child(generator_audio)
	_label(floor_props["Basement"],"KEEP THE BATHROOM CIRCUIT ISOLATED",Vector3(4.14,BOTTOM+1.44,-25.08))
	_place_container("Basement","battery_cellar","Storage table",Room.BASEMENT_STORAGE,"Nightstand",Vector3(2.94,BOTTOM,-17.24),Vector3.AXIS_Y,.62)
	_label(floor_props["Basement"],"UTILITY",Vector3(-1.24,BOTTOM+2.15,-20.88),PI/2)
	_label(floor_props["Basement"],"GENERATOR",Vector3(2.17,BOTTOM+2.17,-23.22))

func _furnish_attic() -> void:
	_place("Attic","Broken shelf",Vector3(-5.92,STOREY,-10.84),Vector3.AXIS_Y,1.65,90,true)
	_place("Attic","Large storage shelf",Vector3(-4.94,STOREY,-9.65),Vector3.AXIS_Y,1.65,90,true)
	_place("Attic","Large storage shelf",Vector3(-3.68,STOREY,-11.00),Vector3.AXIS_Y,1.53,90,true)
	_place("Attic","Broken shelf",Vector3(-4.13,STOREY,-7.42),Vector3.AXIS_Y,1.47,0,true)
	_place_container("Attic","rafter_trunk","Rafter trunk",Room.ATTIC,"Storage trunk - closed",Vector3(-2.40,STOREY,-7.54),Vector3.AXIS_X,1.18,7)
	_place_container("Attic","dusty_boxes","Dusty cardboard boxes",Room.DUSTY_STORAGE,"Cardboard box group",Vector3(-.95,STOREY,-6.07),Vector3.AXIS_Y,.76)
	_place_container("Attic","dusty_trunk","Dusty storage trunk",Room.DUSTY_STORAGE,"Storage trunk - closed",Vector3(.82,STOREY,-4.72),Vector3.AXIS_X,.85)
	_place_container("Attic","dusty_bookshelf","Bookshelf",Room.DUSTY_STORAGE,"Bookcase with books",Vector3(-1.04,STOREY,-11.0),Vector3.AXIS_Y,1.34,90)
	_place_container("Attic","secret_drawers","Secret room drawers",Room.ATTIC,"Storage drawers",Vector3(5.31,STOREY,-7.52),Vector3.AXIS_Y,.68)
	_place_container("Attic","secret_boxes","Secret room boxes",Room.ATTIC,"Cardboard box group",Vector3(5.79,STOREY,-11.03),Vector3.AXIS_Y,.78)
	_place_container("Attic","artifact_attic","Secret room trunk",Room.ATTIC,"Storage trunk - closed",Vector3(2.61,STOREY,-11.37),Vector3.AXIS_X,.72)
	_place_container("Attic","battery_attic","Attic side table",Room.ATTIC,"Nightstand",Vector3(2.53,STOREY,-7.40),Vector3.AXIS_Y,.62)
	_place_container("Attic","battery_attic_spare","Spare storage table",Room.ATTIC,"Nightstand",Vector3(5.55,STOREY,-10.29),Vector3.AXIS_Y,.62)
	_label(floor_props["Attic"],"RAFTERS",Vector3(-1.37,STOREY+2.19,-9.24),PI/2)
	_label(floor_props["Attic"],"SECRET ROOM",Vector3(1.54,STOREY+2.19,-9.24),-PI/2)

func _imported(floor_name: String, path: String, title: String, center: Vector3, size: Vector3) -> Node3D:
	if !ResourceLoader.exists(path):
		return null
	var model := _fit(load(path),title,center,size)
	model.reparent(floor_props[floor_name])
	return model

func _place_container(floor_name: String,key: String,title: String,room: Room,prop: String,at: Vector3,axis: int,size: float,yaw := 0.0) -> void:
	var container := _place(floor_name,prop,at,axis,size,yaw,true)
	var collider := container.find_children("*","StaticBody3D",true,false)[0]
	focus.register(key,container,collider)
	var bounds: Vector3 = container.get_meta("size")
	register_points[key] = at+Vector3.UP*bounds.y*.65
	containers.register(key,title,room)

func _label(parent: Node3D,value: String,at: Vector3,yaw:=0.0) -> Label3D:
	var sign := Label3D.new()
	sign.text = value
	sign.font_size = 42
	sign.pixel_size = .0028
	sign.outline_size = 5
	sign.modulate = Color("ede1bf")
	sign.position = at
	sign.rotation.y = yaw
	parent.add_child(sign)
	return sign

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
	if !keypad:
		keypad = optional_prop(KEYPAD_PATH).instantiate()
		keypad.name = "ExitKeypad"
		ground.add_child(keypad)
		keypad.position = keypad_at
	if keypad:
		_prop_target("keypad",keypad,keypad_at+Vector3.FORWARD*(-.06),Vector3(.25,.28,.2))
	_label(ground,"EXIT",EXIT_CENTER+Vector3(0,2.29,.13))
	_place_exit_inscription(ground)

func _place_exit_inscription(ground: Node3D) -> void:
	var plate := Node3D.new()
	plate.name = "ExitInscription"
	plate.position = EXIT_CENTER+Vector3(-1.43,1.38,.105)
	ground.add_child(plate)
	_prop_target("exit_inscription",plate,plate.global_position,Vector3(1.16,1.04,.12))
	var inscription := _label(plate,EXIT_INSCRIPTION,Vector3.UP*.23)
	var sequence := _label(plate,EXIT_SEQUENCE,Vector3.DOWN*.10)
	for sign in [inscription,sequence]:
		sign.font_size = 29
		sign.pixel_size = .0020
		sign.outline_size = 3
		sign.shaded = true
		sign.width = 550
		sign.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _setup_house_lights() -> void:
	torch_lamp.position = Vector3(.17,2.18,-1.33)
	torch_lamp.light_color = Color("ffe0a2")
	torch_lamp.light_energy = 1.8
	torch_lamp.omni_range = 6.0
	add_child(torch_lamp)
	safe_lamp.position = to_local(bathroom_zone.global_position)+Vector3.UP*.65
	safe_lamp.light_energy = 1.25
	safe_lamp.light_color = Color("dfb872")
	safe_lamp.omni_range = 2.35
	safe_lamp.shadow_enabled = true
	add_child(safe_lamp)
	safe_lamp.hide()
	var ward_shape := bathroom_ward.get_node("Solid") as CollisionShape3D
	var ward_size := (ward_shape.shape as BoxShape3D).size
	ward_clearance = AABB(-ward_size*.5,ward_size).grow(probe.radius+spirit.safe_margin)
	beam.light_energy = TORCH_ENERGY
	beam.light_color = Color("ffe0a0")
	low_light.light_energy = .11

func _setup_hud_polish() -> void:
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("c69b55")
	var track := StyleBoxFlat.new()
	track.bg_color = Color("33281b")
	sprint_bar.add_theme_stylebox_override("fill",fill)
	sprint_bar.add_theme_stylebox_override("background",track)
	sprint_bar.position = Vector2(18,344)
	sprint_bar.size = Vector2(84,3)
	objective.add_theme_font_size_override("font_size",13)
	objective.add_theme_color_override("font_color",AMBER)
	hint.add_theme_font_size_override("font_size",14)
	hint.position.y = 315

func _setup_keypad() -> void:
	keypad_panel.position = Vector2(171,118)
	keypad_panel.size = Vector2(298,117)
	keypad_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := StyleBoxFlat.new()
	face.bg_color = Color("191612")
	face.border_color = Color("8d7145")
	face.set_border_width_all(1)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		face.set_content_margin(side,12)
	keypad_panel.add_theme_stylebox_override("panel",face)
	var rows := VBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation",7)
	keypad_panel.add_child(rows)
	var controls := Label.new()
	controls.text = "Enter  Submit   Backspace  Delete   Esc  Close"
	for label in [keypad_title,keypad_value,controls]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(label)
	keypad_title.add_theme_font_size_override("font_size",14)
	keypad_value.add_theme_font_size_override("font_size",26)
	keypad_value.add_theme_color_override("font_color",AMBER)
	controls.add_theme_font_size_override("font_size",11)
	controls.add_theme_color_override("font_color",Color("c5ac83"))
	hud.add_child(keypad_panel)
	keypad_panel.hide()

func _input(event: InputEvent) -> void:
	if inspection.visible:
		if event is InputEventKey and event.pressed and !event.echo:
			if event.keycode == KEY_ESCAPE:
				inspection.close()
			elif event.is_action_pressed("interact"):
				_inspect_contents()
		return
	if keypad_open and event is InputEventKey and event.pressed and !event.echo:
		if event.keycode == KEY_ESCAPE or event.is_action_pressed("interact"):
			_hide_keypad()
			return
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_submit_keypad()
			return
		if event.keycode == KEY_BACKSPACE:
			keypad_message = ""
			keypad_input = keypad_input.left(-1)
			audio_cues.nearby(audio_cues.keypad_click)
			_draw_keypad()
			return
		var digit := -1
		if event.keycode >= KEY_0 and event.keycode <= KEY_9:
			digit = event.keycode-KEY_0
		elif event.keycode >= KEY_KP_0 and event.keycode <= KEY_KP_9:
			digit = event.keycode-KEY_KP_0
		if digit >= 0 and keypad_input.length()<CODE.length():
			keypad_message = ""
			keypad_input += str(digit)
			audio_cues.nearby(audio_cues.keypad_click)
			_draw_keypad()
		return
	if event.is_action_pressed("use_mask") and blackout and !capture_started and !ended:
		var time_left := remaining
		if opening.phase == DeliveryOpening.Phase.FIRST_ENCOUNTER:
			time_left = DeliveryOpening.FAILURE_AT + torch_off_seconds - opening.elapsed
		if artifacts.activate_mask(time_left,cycle):
			_mask_outline()
			audio_cues.nearby(audio_cues.artifact_activation)
		return
	super._input(event)

func _submit_keypad() -> void:
	if keypad_input.length() != CODE.length():
		keypad_message = "Enter all three digits"
	elif keypad_input != CODE:
		behaviour.reject_code()
		keypad_message = "Code rejected"
		keypad_input = ""
		audio_cues.nearby(audio_cues.keypad_rejected)
	elif !containers.has_all_clues():
		keypad_message = "Find all three clues first"
		keypad_input = ""
	else:
		_hide_keypad()
		audio_cues.nearby(audio_cues.keypad_unlocked)
		_open_exit()
		return
	_draw_keypad()

func _draw_keypad() -> void:
	keypad_title.text = "Door keypad" if keypad_message.is_empty() else keypad_message
	keypad_title.modulate = Color("e4bd81") if !keypad_message.is_empty() else Color.WHITE
	keypad_value.text = "   ".join((keypad_input + "Â·".repeat(CODE.length()-keypad_input.length())).split(""))

func _hide_keypad() -> void:
	keypad_open = false
	keypad_panel.hide()

func _open_exit() -> void:
	if door_open:
		return
	door_open = true
	audio_cues.spatial(audio_cues.door_creak,door.global_position+Vector3.UP)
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
	hint.modulate = AMBER

func _interact(key: String) -> void:
	if containers.slots.has(key):
		focus.select("")
		audio_cues.spatial(audio_cues.container_open,to_global(register_points[key]))
		inspection.inspect(key,containers.slots[key])
		return
	match key:
		"couch":
			if !opening.begin():
				return
			pizza.show()
			front_leaf.hide()
			infill.show()
			infill_body.collision_layer = 1
			_feedback("The door vanished. Take the yellow torch.")
			audio_cues.cut_power()
			_play_opening_cue(house_power_cut_sample)
			_update_light()
		"torch":
			if !delivered or has_torch:
				return
			has_torch = true
			remaining = torch_on_seconds
			lit_cycle_duration = remaining
			_consume(key)
			torch_prop.hide()
			torch_glow.hide()
			_update_light()
		"generator":
			if !_unseal_artifact(Seal.GENERATOR):
				return
			_consume(key)
			_power_bathroom()
			audio_cues.power_at(generator_audio.global_position)
			_feedback("Generator online. The bathroom is protected.")
		"mount":
			if artifacts.mount_painting():
				_mount_painting()
		"exit_inscription":
			focus.select("")
			inspection.read_inscription(EXIT_INSCRIPTION,EXIT_SEQUENCE)
		"keypad","exit":
			if delivered and !door_open:
				if opening.phase != DeliveryOpening.Phase.COMPLETE:
					_feedback("The keypad is dead.")
					return
				keypad_input = ""
				keypad_message = ""
				keypad_open = true
				keypad_panel.show()
				_draw_keypad()

func _inspect_contents() -> void:
	var key := inspection.active_id
	if key.is_empty():
		inspection.close()
		return
	var item := containers.resolve(key)
	if item.is_empty():
		inspection.close()
		return
	match item:
		"mask":
			_unseal_artifact(Seal.MASK)
		"painting":
			artifacts.carry_painting()
		"wine":
			_unseal_artifact(Seal.WINE)
		"battery":
			spare_count += 1
			_feedback("Spare cell collected.")
	inspection.inspect(key,containers.slots[key])

func _unseal_artifact(seal: ArtifactRun.Seal) -> bool:
	if !artifacts.unseal(seal):
		return false
	behaviour.escalate(1.0)
	mood.distort(.24,.47)
	if seal != Seal.GENERATOR or generator_start_sample == null:
		audio_cues.nearby(audio_cues.artifact_activation)
	return true

func _mount_painting() -> void:
	behaviour.escalate(2.6)
	var rest := painting_frame.position
	var tilt := painting_frame.rotation.z
	painting_frame.position += Vector3(-.045,.028,0)
	painting_frame.rotation.z += .05
	painting_frame.show()
	var settle := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC)
	settle.tween_property(painting_frame,"position",rest,.36)
	settle.tween_property(painting_frame,"rotation:z",tilt,.52)
	painting_silence = 1.6
	audio_cues.duck_power(1.4)
	haunt_audio.stop()
	step_audio.stop()
	distant_entity_audio.stop()
	haunts.start()
	if has_torch:
		flicker_left = 1.02
	mood.distort(.95,1.02)
	audio_cues.spatial(audio_cues.painting_placement,painting_frame.global_position)
	_feedback("The frame settles. The house goes still.")

func _update_light() -> void:
	super._update_light()
	_update_torch_beam()
	if !delivered:
		main_env.ambient_light_energy = .43
	elif opening.phase != DeliveryOpening.Phase.COMPLETE or !has_torch:
		# Preserve a trace of ambient visibility after the house loses power.
		main_env.ambient_light_energy = .012
	hands.visible = has_torch and !blackout
	torch_lamp.visible = !delivered
	if !blackout:
		artifacts.tick_mask(0.0,false)
		_mask_outline()
	if blackout:
		_hide_keypad()
		inspection.close()
	if mood.environment != null:
		mood.lighting(blackout,curtain.color)

func _update_torch_beam() -> void:
	var torch_on := delivered and !blackout and !opening.torch_flickers_off()
	torch_glow.visible = torch_on and !has_torch
	beam.visible = torch_on and has_torch

func _play_opening_cue(sample: AudioStream) -> void:
	if sample != null:
		opening_audio.stream = sample
		opening_audio.play()

func _opening_warning() -> void:
	behaviour.escalate(.7)
	if has_torch:
		audio_cues.nearby(audio_cues.torch_flicker)
		mood.distort(.45,.48)
	var whisper := distant_entity_sample if distant_entity_sample else audio_cues.distant_whisper
	if whisper != null:
		distant_entity_audio.global_position = spirit.global_position + Vector3.UP
		distant_entity_audio.stream = whisper
		distant_entity_audio.play()

func _opening_failure() -> void:
	behaviour.escalate(.7)
	_play_opening_cue(torch_failure_sample)
	_set_blackout(true)

func _opening_recovery() -> void:
	remaining = torch_on_seconds
	lit_cycle_duration = remaining
	_set_blackout(false)
	_feedback("The torch sputters back to life." if has_torch else "The surge passed. Find the yellow torch.")

func _set_blackout(active: bool) -> void:
	var was_hunting := behaviour.is_hunting()
	if active:
		behaviour.enter_darkness(opening.phase == DeliveryOpening.Phase.FIRST_ENCOUNTER)
		_clear_haunt_visual()
		flicker_left = 0.0
		light_return_glimpse = 0.0
	else:
		behaviour.leave_darkness()
		if was_hunting:
			light_return_glimpse = 1.0
	super._set_blackout(active)
	if !active and mood.environment != null:
		mood.distort(.24,.45)
	if active and !behaviour.is_hunting():
		spirit.switch(Ghost.State.BACK_IDLE)
	_sync_ghost_visibility()

func _cycle(dt: float) -> void:
	if opening.phase != DeliveryOpening.Phase.COMPLETE:
		opening.advance(dt,torch_off_seconds)
		if opening.phase == DeliveryOpening.Phase.COUNTDOWN:
			_update_torch_beam()
		return
	if !has_torch:
		return
	var previous := blackout
	super._cycle(dt)
	if previous and !blackout:
		if artifacts.painting_mounted:
			remaining = maxf(1.0,remaining-PAINTING_LIGHT_PENALTY)
		if spare_count > 0:
			spare_count -= 1
			remaining += 2.5
		lit_cycle_duration = remaining

func _move_player(dt: float) -> void:
	var axis := Input.get_vector("walk_left","walk_right","walk_forward","walk_back") if !keypad_open and !inspection.visible else Vector2.ZERO
	if blackout and artifacts.is_unsealed(Seal.MASK):
		axis = -axis
	var sprinting := !axis.is_zero_approx() and Input.is_action_pressed("sprint") and !exhausted
	stamina = clampf(stamina+(-dt/4.0 if sprinting else dt/6.0),0,1)
	if stamina <= .00001:
		exhausted = true
	elif stamina > .2500001:
		exhausted = false
	sprint_bar.value = stamina
	var walk_speed := (4.5 if sprinting else 3.0) * artifacts.player_speed_factor()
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

func _in_bathroom(at: Vector3) -> bool:
	return bathroom_bounds.has_point(bathroom_zone.to_local(to_global(at)))

func _inside_safe(at: Vector3) -> bool:
	return artifacts.is_unsealed(Seal.GENERATOR) and _in_bathroom(at)

func _ghost_at_ward() -> Vector3:
	return bathroom_ward.to_local(spirit.global_position+Vector3.UP*.86)

func _power_bathroom() -> void:
	bathroom_ward.set_collision_layer_value(BATHROOM_WARD_LAYER,true)
	ghost_leaving_bathroom = _in_bathroom(spirit.position) or ward_clearance.has_point(_ghost_at_ward())
	_close_bathroom_route(!ghost_leaving_bathroom)
	safe_lamp.show()
	bathroom_power_sign.show()
	if generator_audio.stream:
		generator_audio.play()

func _close_bathroom_route(closed: bool) -> void:
	spirit.set_collision_mask_value(BATHROOM_WARD_LAYER,closed)
	nav.set_point_disabled(BATHROOM_DOOR_POINT,closed)
	nav.set_point_disabled(BATHROOM_INSIDE_POINT,closed)

func _move_ghost(dt: float) -> void:
	if !delivered:
		return
	var origin := spirit.position
	if light_return_glimpse > .45 and !blackout:
		spirit.velocity = Vector3.ZERO
		spirit.player.pause()
		return
	if !spirit.player.is_playing():
		spirit.player.play()
	if ghost_leaving_bathroom and _ghost_at_ward().x <= ward_clearance.position.x:
		ghost_leaving_bathroom = false
		_close_bathroom_route(true)
	var protected_player := _inside_safe(player.position)
	var guard_post := to_local(bathroom_guard_post.global_position)
	if behaviour.is_hunting():
		var goal := guard_post if protected_player or ghost_leaving_bathroom else player.position
		var heading := (_route_target(goal)-origin).slide(Vector3.UP)
		var waiting := protected_player and origin.distance_squared_to(goal) < .01
		spirit.switch(Ghost.State.BACK_IDLE if waiting else Ghost.State.CHASE)
		spirit.face(heading,dt,15)
		var base_speed := 2.05 if opening.phase == DeliveryOpening.Phase.FIRST_ENCOUNTER else GHOST_CHASE_SPEED
		var speed := base_speed + artifacts.ghost_speed_bonus()
		_ground_move(spirit,heading.normalized()*minf(speed,heading.length()/dt),dt)
		if _contact(spirit,player) and !protected_player:
			_capture()
			return
		_ghost_steps(origin,dt,.31 * GHOST_CHASE_SPEED / speed)
	elif ghost_leaving_bathroom:
		_walk_ghost_toward(guard_post,GHOST_RETREAT_SPEED,dt)
	elif (behaviour.state == GhostBehaviour.State.STALKING and opening.phase == DeliveryOpening.Phase.COMPLETE
			and light_return_glimpse <= 0.0 and !protected_player):
		_stalk(dt)
		_ghost_steps(origin,dt,.68)
	else:
		spirit.back_to(player.position,dt)
		var retreat := Vector3(0,0,-1)
		var away := (origin-player.position).normalized()
		var strolling := !blackout and has_torch and absf(origin.y)<.08 and absf(origin.x)<.85 and origin.z > -11.7 and away.dot(retreat) > .75 and _route_clear(origin,origin+retreat*.5)
		spirit.switch(Ghost.State.WALK_AWAY if strolling else Ghost.State.BACK_IDLE)
		_ground_move(spirit,retreat*(GHOST_RETREAT_SPEED+artifacts.ghost_speed_bonus()) if strolling else Vector3.ZERO,dt)

func _walk_ghost_toward(goal: Vector3, speed: float, dt: float) -> void:
	var heading := (_route_target(goal)-spirit.position).slide(Vector3.UP)
	spirit.back_to(player.position,dt)
	spirit.switch(Ghost.State.WALK_AWAY if heading.length_squared() > .003 else Ghost.State.BACK_IDLE)
	_ground_move(spirit,heading.normalized()*minf(speed+artifacts.ghost_speed_bonus(),heading.length()/dt),dt)

func _stalk(dt: float) -> void:
	stalk_repath_left -= dt
	if stalk_repath_left <= 0.0:
		stalk_goal = _stalk_anchor()
		stalk_repath_left = 2.6 - behaviour.aggression*.15
	_walk_ghost_toward(stalk_goal,GHOST_STALK_SPEED,dt)

func _stalk_anchor() -> Vector3:
	var best := INF
	var goal := spirit.position
	for id in nav.get_point_ids():
		if nav.is_point_disabled(id):
			continue
		var point := nav.get_point_position(id)
		var distance := player.position.distance_to(point)
		if absf(point.y-player.position.y) > .45 or distance < 2.7 or distance > 7.0:
			continue
		var exposure := 1.5 if _clear(player.position,point) else 0.0
		var score := absf(distance-(4.8-behaviour.aggression*.16)) + exposure + point.distance_to(spirit.position)*.14
		if score < best:
			best = score
			goal = point
	return goal

func _ghost_steps(origin: Vector3, dt: float, interval: float) -> void:
	if !step_audio.stream or origin.distance_squared_to(spirit.position) <= .00001:
		return
	if painting_silence > 0.0 and !behaviour.is_hunting():
		return
	next_step -= dt
	if next_step <= 0.0:
		next_step = interval
		if !audio_cues.entity_footsteps:
			step_audio.stream = stalker.next_take(&"heel" if behaviour.is_hunting() else &"soft_sole")
		step_audio.play()

func _mask_outline() -> void:
	var show_sight := blackout and !capture_started and artifacts.mask_seconds_left > 0
	if sight_active == show_sight:
		return
	sight_active = show_sight
	for mesh in spirit.rig.find_children("*","MeshInstance3D",true,false):
		mesh.material_overlay = mask_sight if sight_active else null
	_sync_ghost_visibility()

func _sync_ghost_visibility() -> void:
	spirit.rig.visible = behaviour.is_hunting() or sight_active or light_return_glimpse > 0.0

func _tick_horror(dt: float) -> void:
	if !delivered:
		return
	light_return_glimpse = maxf(0.0,light_return_glimpse-dt)
	painting_silence = maxf(0.0,painting_silence-dt)
	var protected := _inside_safe(player.position)
	var can_present := !blackout and !protected and !keypad_open and !inspection.visible
	var allowed := can_present and painting_silence <= 0.0 and light_return_glimpse <= 0.0
	stalker.tick(self,dt,allowed)
	var free := allowed and haunt_visual_left <= 0 and !stalker.footsteps_busy()
	if free and stalker.pending != &"" and behaviour._cue_left < 1.0:
		if stalker.cross_hall(self,stalker.pending):
			behaviour._cue_left = 2.5
			free = false
	_present_ghost_cue(behaviour.advance(dt,free))
	flicker_left = maxf(0.0,flicker_left-dt) if can_present else 0.0
	var falter := flicker_left > 0.0 and fmod(flicker_left,.15) > .05
	beam.light_energy = TORCH_ENERGY*(.20 if falter else 1.0)
	_tick_painting_haunts(dt)
	_sync_ghost_visibility()

func _present_ghost_cue(cue: GhostBehaviour.Cue) -> void:
	if cue == GhostBehaviour.Cue.NONE or haunt_visual_left > 0 or stalker.footsteps_busy():
		return
	match cue:
		GhostBehaviour.Cue.CROSS,GhostBehaviour.Cue.RUN,GhostBehaviour.Cue.CRAWL:
			var action := &"Walk" if cue == GhostBehaviour.Cue.CROSS else (&"Chase" if cue == GhostBehaviour.Cue.RUN else &"Crawl")
			if action == &"Crawl" and !spirit.player.has_animation(action): action = &"Chase"
			if !stalker.cross_hall(self,action):
				stalker.pending = action
				if !stalker.peek(self): stalker.rush(self)
		GhostBehaviour.Cue.SNAP:
			if !stalker.snap(self): stalker.start_trail(self)
		GhostBehaviour.Cue.FOOTSTEPS:
			stalker.start_trail(self)
		GhostBehaviour.Cue.SWIPE,GhostBehaviour.Cue.DROP,GhostBehaviour.Cue.RISE:
			if stalker.burst_lock > 0:
				if !stalker.snap(self): stalker.start_trail(self)
			else:
				stalker.burst(self,cue)
		GhostBehaviour.Cue.FACE:
			if stalker.face_lock <= 0 and stalker.burst_lock <= 0: stalker.flash(self)
			else: stalker.peek(self)
		GhostBehaviour.Cue.RUSH:
			stalker.rush(self)
		GhostBehaviour.Cue.NOISE:
			_play_haunt_noise()
		GhostBehaviour.Cue.FLICKER:
			if has_torch:
				flicker_left = .46
				mood.distort(.42,.58)
				audio_cues.nearby(audio_cues.torch_flicker)
		GhostBehaviour.Cue.DOORWAY,GhostBehaviour.Cue.GLIMPSE,GhostBehaviour.Cue.BEHIND:
			_show_apparition(cue)

func _tick_painting_haunts(dt: float) -> void:
	if haunt_visual_left > 0:
		haunt_visual_left = maxf(0.0,haunt_visual_left-dt)
		var approached := is_instance_valid(apparition) and player.position.distance_to(apparition.position) < apparition_near_limit
		if haunt_visual_left == 0.0 or blackout or _inside_safe(player.position) or approached:
			_clear_haunt_visual(blackout or _inside_safe(player.position))
	if (opening.phase != DeliveryOpening.Phase.COMPLETE or _inside_safe(player.position)
		or keypad_open or inspection.visible or blackout or painting_silence > 0.0):
		return
	if haunt_visual_left > 0 or stalker.footsteps_busy(): return
	match haunts.tick(dt):
		PaintingHaunts.Cue.NOISE:
			_play_haunt_noise()
		PaintingHaunts.Cue.APPARITION:
			_show_apparition(GhostBehaviour.Cue.GLIMPSE)
		PaintingHaunts.Cue.SCARE:
			_clear_haunt_visual()
			_show_face(true)
			scare_display.self_modulate.a = .72
			haunting_scare = true
			haunt_visual_left = .23

func _play_haunt_noise() -> void:
	var samples: Array[AudioStream] = []
	for sample in painting_noise_samples + [distant_entity_sample,audio_cues.distant_whisper]:
		if sample != null and !samples.has(sample):
			samples.append(sample)
	if samples.is_empty():
		stalker.start_trail(self)
		return
	var origins: Array[Vector3] = []
	for id in nav.get_point_ids():
		if nav.is_point_disabled(id):
			continue
		var point := nav.get_point_position(id)
		var distance := player.position.distance_to(point)
		if absf(point.y-player.position.y) < .24 and distance > 2.5 and distance < 9.0:
			origins.append(point)
	var origin := spirit.global_position if origins.is_empty() else origins.pick_random() as Vector3
	haunt_audio.global_position = origin+Vector3.UP*.25
	haunt_audio.stream = samples.pick_random()
	haunt_audio.pitch_scale = randf_range(.86,1.05)
	haunt_audio.play()

func _show_apparition(cue: GhostBehaviour.Cue) -> void:
	if is_instance_valid(apparition) or haunting_scare or light_return_glimpse > 0.0:
		return
	if cue != GhostBehaviour.Cue.BEHIND:
		if stalker.peek(self): return
		if cue == GhostBehaviour.Cue.DOORWAY: return
		if stalker.cross_hall(self,&"Walk"): return
	# A rear glimpse starts outside the frustum and moves away from the player.
	for point in _glimpse_waypoints(true,false):
		var away := (point-player.position).slide(Vector3.UP).normalized()
		var finish := point+away*1.15
		if !_clear(point,finish) or _inside_safe(finish): continue
		stalker.start(self,point,away,&"Walk",1.35)
		stalker.path = PackedVector3Array([point,finish])
		return

func _glimpse_doorways() -> Array[Vector3]:
	var anchors: Array[Vector3] = []
	for floor_name in GLIMPSE_HEADERS:
		for header_name in GLIMPSE_HEADERS[floor_name]:
			var header := floor_roots[floor_name].get_node(header_name) as Node3D
			var opening := to_local(header.global_position)-Vector3.UP*2.35
			var viewer_side := player.position.x-opening.x
			if absf(viewer_side) < .65 or absf(opening.z-player.position.z) > absf(viewer_side)*3.0:
				continue
			var normal := Vector3.RIGHT*signf(viewer_side)
			var side := Vector3.UP.cross(normal)
			var half := (header.get_node("Surface").mesh as BoxMesh).size.z*.5
			var point := opening-normal*.27-side*(half-.36)
			# Correct for parallax when looking down the hall at a shallow angle.
			point.z += (opening.z-player.position.z)*.12/absf(viewer_side)
			var distance := point.distance_to(player.position)
			if absf(point.y-player.position.y) > .24 or distance < 3.7 or distance > 10.0 or _inside_safe(point):
				continue
			var chest := to_global(opening+Vector3.UP*1.2)
			var ray := PhysicsRayQueryParameters3D.create(camera.global_position,chest,1)
			if camera.is_position_in_frustum(chest) and get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				anchors.append(point)
	return anchors

func _glimpse_waypoints(behind: bool, distant: bool) -> Array[Vector3]:
	var anchors: Array[Vector3] = []
	var rear := camera.global_basis.z.slide(Vector3.UP).normalized()
	var min_distance := 4.2 if distant else 2.2
	var max_distance := 9.5 if distant else 5.8
	for id in nav.get_point_ids():
		if nav.is_point_disabled(id):
			continue
		var point := nav.get_point_position(id)
		var offset := point-player.position
		var distance := offset.length()
		if absf(offset.y) > .2 or distance < min_distance or distance > max_distance or _inside_safe(point):
			continue
		var in_view := camera.is_position_in_frustum(to_global(point+Vector3.UP*1.2))
		var facing_matches := rear.dot(offset.normalized()) > .5 and !in_view if behind else in_view
		if !facing_matches:
			continue
		if _clear(player.position,point):
			anchors.append(point)
	return anchors

func _clear_haunt_visual(cancel_audio := true) -> void:
	stalker.interrupt(cancel_audio)
	haunt_visual_left = 0.0
	if is_instance_valid(apparition):
		apparition.queue_free()
		apparition = null
	if haunting_scare:
		haunting_scare = false
		scare_display.hide()
		scare_display.queue_free()
		scare_view.queue_free()

func _capture() -> void:
	_clear_haunt_visual()
	haunt_audio.stop()
	distant_entity_audio.stop()
	opening_audio.stop()
	audio_cues.stop()
	mood.clear()
	torch_status.hide()
	super._capture()

func _frame_scare(view: Camera3D) -> void:
	view.fov = 37
	view.position = Vector3(.02,1.385,1.06)
	view.look_at(Vector3(.015,1.27,.22))

func _escape() -> void:
	if ended:
		return
	_clear_haunt_visual()
	haunt_audio.stop()
	step_audio.stop()
	distant_entity_audio.stop()
	opening_audio.stop()
	audio_cues.stop()
	mood.clear()
	torch_status.hide()
	_hide_keypad()
	inspection.close()
	super._escape()
	hint.hide()
	ending.finish(artifacts.seals_broken)
	var cue := audio_cues.ending_completed if ending.outcome == DeliveryEnding.Outcome.COMPLETED else audio_cues.ending_cancelled
	audio_cues.nearby(cue)

func _setup_route() -> void:
	probe.radius = .254
	var doorway := to_local(bathroom_ward.global_position)*Vector3(1,0,1)
	var nodes: Array[Vector3] = [
		Vector3(0,0,-1.6),Vector3(0,0,-4.38),Vector3(0,0,-5.57),Vector3(0,0,-7.90),
		Vector3(.55,0,-9.28),Vector3(-.2,0,-11.9),Vector3(-2.42,0,-12.06),Vector3(-3.81,0,-12.82),
		Vector3(-2.84,0,-14.46),Vector3(-3.12,0,-10.05),Vector3(-3.12,0,-8.88),Vector3(-2.46,0,-7.9),
		Vector3(2.47,0,-9.28),Vector3(3.25,0,-9.28),doorway-Vector3.RIGHT*.79,doorway+Vector3.RIGHT*.66,
		Vector3(4.06,0,-13.31),Vector3(-.70,0,-12.06),Vector3(-.70,1.52,-14.18),Vector3(-.70,STOREY,-16.35),
		Vector3(-.70,STOREY,-16.89),Vector3(.86,STOREY,-16.88),Vector3(.86,STOREY,-13.15),Vector3(.7,STOREY,-10.9),
		Vector3(.35,STOREY,-9.23),Vector3(-2.13,STOREY,-9.24),Vector3(-3.03,STOREY,-9.10),Vector3(-5.22,STOREY,-8.30),
		Vector3(2.46,STOREY,-9.24),Vector3(3.93,STOREY,-9.24),Vector3(.1,STOREY,-5.15),Vector3(.86,0,-13.23),
		Vector3(.86,-1.53,-14.81),Vector3(.86,BOTTOM,-16.37),Vector3(.84,BOTTOM,-17.04),Vector3(.84,BOTTOM,-19.63),
		Vector3(.24,BOTTOM,-20.88),Vector3(-2.16,BOTTOM,-20.88),Vector3(-4.5,BOTTOM,-20.88),
		Vector3(2.16,BOTTOM,-22.15),Vector3(2.16,BOTTOM,-23.91),Vector3(3.38,BOTTOM,-24.12),
		Vector3(3.2,BOTTOM,-18.34)
	]
	for i in nodes.size():
		nav.add_point(i,nodes[i])
	for edge in [
		[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,7],[7,8],[6,9],[9,10],[10,11],[11,3],
		[4,12],[12,13],[5,14],[14,15],[15,16],[5,17],[17,18],[18,19],[19,20],[20,21],[21,22],[22,23],
		[23,24],[24,25],[25,26],[26,27],[24,28],[28,29],[24,30],
		[14,31],[31,32],[32,33],[33,34],[34,35],[35,36],[36,37],[37,38],[36,39],[39,40],[40,41],[35,42]
	]:
		nav.connect_points(edge[0],edge[1])

func _route_clear(from: Vector3, to: Vector3) -> bool:
	var ward_mask := spirit.collision_mask & (1 << (BATHROOM_WARD_LAYER-1))
	return _clear(from,to,1 | ward_mask)

func _route_target(goal: Vector3) -> Vector3:
	if absf(spirit.position.y-goal.y)<.18 and _route_clear(spirit.position,goal):
		return goal
	var start := _reachable(spirit.position)
	var end := _reachable(goal)
	if start < 0 or end < 0:
		return spirit.position
	var route := nav.get_point_path(start,end)
	if route.size() > 1 and route[0].distance_to(spirit.position)<.29:
		return route[1]
	for index in range(route.size()-1,-1,-1):
		if _route_clear(spirit.position,route[index]):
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
		if absf(where.y-from.y)<1.65 and candidate < distance and _route_clear(from,where):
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
	if behaviour.is_hunting() and _contact(player,spirit) and !_inside_safe(player.position):
		_capture()
		return
	_move_ghost(dt)
	if capture_started:
		return
	artifacts.tick_mask(dt,blackout)
	_mask_outline()
	_tick_horror(dt)
	mood.tick(dt)
	var charge := remaining/maxf(lit_cycle_duration,.01)
	if opening.phase == DeliveryOpening.Phase.COUNTDOWN:
		charge = 1.0-opening.elapsed/DeliveryOpening.FAILURE_AT
	torch_status.refresh(has_torch,blackout,charge,spare_count)
	sprint_bar.visible = !blackout and !inspection.visible and !keypad_open and stamina < .999
	if blackout:
		return
	clue_time = maxf(0.0,clue_time-dt)
	if clue_time == 0.0:
		hint.modulate = Color.WHITE
	var target := "" if (inspection.visible or keypad_open) else _aim()
	if (target == "couch" and delivered) or (target == "torch" and !delivered):
		target = ""
	if target == "mount" and !artifacts.painting_carried:
		target = ""
	if door_open and target in ["exit","keypad"]:
		target = ""
	focus.select(target)
	objective.visible = true
	objective.text = "Find the exit clues   %d / 3" % containers.read_clues.size()
	if !delivered:
		objective.text = "Leave the pizza on the living room couch"
	elif !has_torch:
		objective.text = "Take the yellow torch"
	if _inside_safe(player.position):
		objective.text = "Bathroom   /   Protected"
	hint.visible = !inspection.visible and !keypad_open and (!target.is_empty() or clue_time>0)
	hint.text = clue_text if clue_time>0 else ""
	if containers.slots.has(target):
		hint.text = "E   Search"
	elif !target.is_empty() and clue_time <= 0:
		var prompt := {
			"torch":"Take torch", "couch":"Leave pizza", "generator":"Unseal generator",
			"mount":"Hang painting", "exit":"Use keypad", "keypad":"Use keypad",
			"exit_inscription":"Read the inscription",
		}
		hint.text = "E   " + prompt.get(target,"")
	status.hide()
	cut_bar.hide()



