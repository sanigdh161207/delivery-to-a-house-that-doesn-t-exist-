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
const PlayerView = preload("res://layout/PlayerView.gd")
const TorchStatus = preload("res://interaction/TorchStatus.gd")
const RunPause = preload("res://layout/RunPause.gd")
const SealArt = preload("res://assets/yellow_seal/SealArt.gd")
const Footsteps = preload("res://assets/yellow_seal/Footsteps.gd")
const HingedDoor = preload("res://interaction/HingedDoor.gd")
const ContainerMotion = preload("res://interaction/ContainerMotion.gd")
const KEY_PROP = preload("res://assets/environment/05 Gameplay/Exit key.glb")
const BATTERY_PROP = preload("res://assets/environment/05 Gameplay/Battery.glb")
const HOOK = preload("res://assets/environment/Kenney Furniture Kit/coatRack.glb")
const STATIC = preload("res://layout/TVStatic.gdshader")
const Room = ContainerManager.Room
const Seal = ArtifactRun.Seal
const CODE_LENGTH := 3
const MAX_HEARTS := 3
const HIT_GRACE := 1.25
const EXIT_INSCRIPTION := "Three things began the end. The order, the play, and the price. Return each to the place named below."
const STOREY := 3.05
const BATHROOM_WARD_LAYER := 5
const BATHROOM_DOOR_POINT := 15
const BATHROOM_INSIDE_POINT := 16
const GHOST_CHASE_SPEED := 2.05
const GHOST_RETREAT_SPEED := .32
const GHOST_STALK_SPEED := 1.05
const HUNT_STEP_LENGTH := .86
const STALK_STEP_LENGTH := .70
const TORCH_ENERGY := 4.05
const TORCH_WARNING_SECONDS := 1.0
const SPILL_ENERGY := .57
const AMBER := Color("eed08f")
const PAINTING_LIGHT_PENALTY := 1.25
const BOTTOM := -3.05
const GLIMPSE_HEADERS := {
	"Ground": ["HallLeftHeader0","HallLeftHeader1","HallRightHeader0","HallRightHeader1"],
	"Attic": ["RaftersJoinHeader0","SecretJoinHeader0"],
	"Basement": ["CellarPartitionHeader0"],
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
var exit_center: Vector3
var house_lights: Array[OmniLight3D] = []
var infill: Node3D
var front_leaf: Node3D
var infill_body: StaticBody3D
var pizza: Node3D
var torch_prop: Node3D
var torch_glow: OmniLight3D
var opening := DeliveryOpening.new()
var delivered: bool:
	get: return opening.phase != DeliveryOpening.Phase.BEFORE_DELIVERY
var tv_audio: AudioStreamPlayer3D
var tv_screen_material: ShaderMaterial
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
var mounted_art: AnimatedSprite3D
var generator_art: AnimatedSprite3D
var attic_art: AnimatedSprite3D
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
var reading_area := CenterContainer.new()
var hands_rest := Vector3.ZERO
var inspection := ContainerInspection.new()
var ending := DeliveryEnding.new()
var mood := HouseMood.new()
var player_view := PlayerView.new()
var player_step_audio := AudioStreamPlayer.new()
var second_step_audio := AudioStreamPlayer.new()
var footsteps := Footsteps.new()
var _alternate_step := false
var _breath_delay := 0.0
var _drip_delay := 5.0
var ghost_stride_left := STALK_STEP_LENGTH * .5
var stride_velocity := Vector2.ZERO
var player_sprinting := false
var torch_status := TorchStatus.new()
var hearts := MAX_HEARTS
var hit_grace_left := 0.0
var heart_status := Label.new()
var crosshair := ColorRect.new()
var carry_status := Label.new()
var hinges := {}
var moving_containers := {}
var held_item := ""
var dropped_items := {}
var drop_count := 0
var basement_unlocked := false
var inscription_read := false
var exit_unlocked := false
var fuses_installed := 0
var torch_damage_delay := 0.0
var torch_damage_dip := 0.0
var pause_menu := RunPause.new()
var spill := SpotLight3D.new()
var look_speed := 1.0
var brightness := 1.0
var reduced_effects := false
var warned_this_cycle := false
var clue_status := Label.new()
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
	_set_hunt_contact(false)
	player.position = floor_roots.Ground.get_node("PlayerStart").position
	spirit.position = floor_roots.Ground.get_node("GhostStart").position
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
	hud.add_child(reading_area)
	reading_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reading_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reading_area.add_child(inspection)
	inspection.closed.connect(_close_container)
	hud.add_child(ending)
	_setup_house_lights()
	add_child(mood)
	mood.install(hud,main_env)
	hud.add_child(torch_status)
	heart_status.position = Vector2(18,12)
	heart_status.add_theme_font_size_override("font_size",15)
	heart_status.add_theme_color_override("font_color",AMBER)
	heart_status.add_theme_constant_override("outline_size",4)
	_refresh_hearts()
	hud.add_child(heart_status)
	clue_status.position = Vector2(18,34)
	clue_status.add_theme_font_size_override("font_size",12)
	clue_status.add_theme_color_override("font_color",AMBER)
	clue_status.add_theme_constant_override("outline_size",4)
	clue_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clue_status.hide()
	hud.add_child(clue_status)
	_setup_hud_polish()
	if audio_cues.entity_footsteps:
		step_audio.stream = audio_cues.entity_footsteps
	step_audio.reparent(self)
	stalker.install(self)
	add_child(player_step_audio)
	add_child(second_step_audio)
	footsteps.load_samples()
	audio_cues.start_room()
	if DisplayServer.get_name() != "headless":
		tv_audio.play()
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
	pause_menu.settings_changed.connect(_apply_settings)
	add_child(pause_menu)
	_update_light()

func _apply_settings(sensitivity: float, level: float, reduce: bool) -> void:
	look_speed = sensitivity
	brightness = level
	reduced_effects = reduce
	mood.reduced_effects = reduce
	inspection.reduced_effects = reduce
	_update_light()

func _install_floor(key: String, scene: PackedScene) -> Node3D:
	var root := scene.instantiate() as Node3D
	art.add_child(root)
	floor_roots[key] = root
	var props := root.get_node_or_null("Furnishings") as Node3D
	if props == null:
		props = Node3D.new()
		props.name = "Furnishings"
		root.add_child(props)
	floor_props[key] = props
	return root

func _build_house() -> void:
	var ground := _install_floor("Ground",GROUND)
	bathroom_zone = ground.get_node("BathroomSafeZone/Bounds")
	bathroom_ward = ground.get_node("BathroomWard")
	bathroom_guard_post = ground.get_node("BathroomGuardPost")
	var room_size := (bathroom_zone.shape as BoxShape3D).size
	bathroom_bounds = AABB(-room_size*.5,room_size)
	_install_floor("Basement",BASEMENT)
	_install_floor("Attic",ATTIC)
	stair_root = STAIRS.instantiate() as Node3D
	art.add_child(stair_root)
	_furnish_ground()
	_furnish_basement()
	_furnish_attic()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	containers.populate(rng,_marked_loot(rng))
	containers.roll_code(rng)
	exit_center = ground.get_node("ExitThreshold").position
	_place_thresholds()



func _marked_loot(rng: RandomNumberGenerator) -> Dictionary:
	var wine_in_attic := rng.randi_range(0,1) == 1
	var cupboard_ids := ["hall_cupboard","kitchen_cupboard","attic_cupboard"]
	var key_cupboard: String = cupboard_ids[rng.randi_range(0,cupboard_ids.size()-1)]
	return {
		key_cupboard: "basement_key",
		"store_boxes": "fuse_a",
		"attic_trunk": "fuse_b",
		"playbill_desk": "playbill",
		"artifact_cellar": "mask",
		"artifact_attic": "painting",
		"painting_clue": "painting_note",
		"observatory_trunk" if wine_in_attic else "artifact_case": "wine",
		"battery_cellar": "battery",
		"battery_attic": "battery",
	}

func _furnish_ground() -> void:
	var ground: Node3D = floor_props.Ground
	var couch := ground.get_node("Living/DeliverySofa") as Node3D
	pizza = couch.get_node("DeliveredPizza")
	_register_solid("couch", couch)
	torch_prop = ground.get_node("Foyer/TorchTable/YellowTorch")
	_prop_target("torch",torch_prop,torch_prop.global_position + Vector3.UP*.04,Vector3(.31,.14,.24))
	torch_glow = OmniLight3D.new()
	torch_prop.add_child(torch_glow)
	torch_glow.position = Vector3.UP*.17
	torch_glow.light_color = Color("ffd167")
	torch_glow.light_energy = .9
	torch_glow.omni_range = 1.75
	torch_glow.hide()

	_bind_container("Ground","Kitchen/SearchCupboard","kitchen_cupboard","Kitchen cupboard",Room.KITCHEN)
	_bind_container("Ground","Hall/LinenShelf","hall_cupboard","Hall cupboard",Room.OTHER)
	_bind_container("Ground","Store/Boxes","store_boxes","Storage boxes",Room.OTHER)
	_bind_container("Ground","Store/Shelves","store_shelves","Storage shelves",Room.OTHER)
	_bind_container("Ground","Bedroom/Wardrobe","bedroom_wardrobe","Wardrobe",Room.MASTER_BEDROOM)
	_bind_container("Ground","Bedroom/BedsideTable","bedroom_table","Bedside table",Room.MASTER_BEDROOM)
	_bind_container("Ground","Bedroom/Drawers","bedroom_drawers","Bedroom drawers",Room.MASTER_BEDROOM)
	var cabinet := ground.get_node("Bathroom/MedicineCabinet") as Node3D
	_prop_target("cabinet",cabinet,cabinet.global_position + Vector3.UP*.20,Vector3(.46,.41,.17))
	containers.register("cabinet","Medicine cabinet",Room.OTHER)
	_add_container_motion("cabinet",cabinet)

	painting_frame = ground.get_node("Hall/PaintingFrame")
	mounted_art = SealArt.place(painting_frame,"painting",Vector3(0,.31,.065),.0068,
		BaseMaterial3D.BILLBOARD_DISABLED)
	var mount := Node3D.new()
	mount.name = "PaintingMount"
	ground.add_child(mount)
	mount.global_position = painting_frame.global_position
	_prop_target("mount",mount,mount.global_position+Vector3(-.035,.30,0),Vector3(.16,.62,.60))
	var hook := _fit(HOOK,"PaintingHook",mount.global_position+Vector3(-.018,.56,0),
		Vector3(.14,.075,.055),null,-PI/2)
	hook.reparent(mount)
	var tv := ground.get_node("Living/MediaCabinet/Television")
	var screen := tv.get_node("Model").find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	tv_screen_material = ShaderMaterial.new()
	tv_screen_material.shader = STATIC
	screen.set_surface_override_material(0,tv_screen_material)
	tv_audio = tv.get_node("StaticAudio")
	for fixture in art.find_children("Bulb","OmniLight3D",true,false):
		if fixture.is_in_group("ground_house_light"):
			house_lights.append(fixture)

func _register_solid(key: String, prop: Node3D) -> void:
	focus.register(key,prop,prop.get_node("Body"))
	var aim := prop.get_node_or_null("Aim") as Marker3D
	if aim:
		register_points[key] = aim.global_position
	else:
		var bounds := prop.get_node("Body/Bounds") as CollisionShape3D
		register_points[key] = bounds.global_position

func _bind_container(floor_name: String, path: String, key: String, title: String, room: Room) -> void:
	var prop := floor_props[floor_name].get_node(path) as Node3D
	_register_solid(key,prop)
	containers.register(key,title,room)
	_add_container_motion(key,prop)

func _add_container_motion(key: String, prop: Node3D) -> void:
	var motion := ContainerMotion.new()
	prop.add_child(motion)
	motion.install(prop)
	moving_containers[key] = motion

func _close_container(key: String) -> void:
	if moving_containers.has(key):
		moving_containers[key].set_open(false)

func _furnish_basement() -> void:
	_bind_container("Basement","FuseBox","fuse","Fuse-box cabinet",Room.BASEMENT_UTILITY)
	_bind_container("Basement","ServiceBench","cellar_files","Workshop desk",Room.BASEMENT_UTILITY)
	_bind_container("Basement","MaskChest","artifact_cellar","Sealed chest",Room.BASEMENT_STORAGE)
	_bind_container("Basement","StoreShelves","cellar_shelves","Storage shelves",Room.BASEMENT_STORAGE)
	_bind_container("Basement","BatteryCrate0","cellar_boxes","Cardboard boxes",Room.BASEMENT_STORAGE)
	_bind_container("Basement","BatteryLocker","battery_cellar","Battery locker",Room.BASEMENT_STORAGE)
	_bind_container("Basement","SupplyLocker","supply_locker","Supply locker",Room.BASEMENT_STORAGE)
	_bind_container("Basement","ArtifactCase","artifact_case","Display case",Room.BASEMENT_STORAGE)
	for index in 4:
		_bind_container("Basement","SupplyChest%d" % index,"supply_%d" % index,"Supply chest",Room.BASEMENT_STORAGE)
	var generator := floor_props.Basement.get_node("Generator") as Node3D
	_register_solid("generator",generator)
	generator_art = SealArt.place(generator,"generator",Vector3.UP*.54,.0105,BaseMaterial3D.BILLBOARD_FIXED_Y)
	generator_audio.stream = generator_start_sample
	generator_audio.volume_db = -14.0
	generator_audio.unit_size = 2.0
	generator_audio.max_distance = 10.0
	generator_audio.position.y = .5
	generator.add_child(generator_audio)
	generator_audio.finished.connect(func(): audio_cues.power_at(generator_audio.global_position))

func _furnish_attic() -> void:
	attic_art = SealArt.place(floor_props.Attic.get_node("SacredPainting"),"painting",
		Vector3.UP*.30,.0061,BaseMaterial3D.BILLBOARD_FIXED_Y)
	_bind_container("Attic","RafterChest","rafter_trunk","Storage trunk",Room.ATTIC)
	_bind_container("Attic","SmallTrunk","attic_trunk","Small trunk",Room.ATTIC)
	_bind_container("Attic","CrateStack","attic_crates","Stacked crates",Room.ATTIC)
	_bind_container("Attic","PlaybillDesk","playbill_desk","Paper on the landing",Room.ATTIC)
	_bind_container("Attic","DustyCrates","dusty_boxes","Wooden crates",Room.DUSTY_STORAGE)
	_bind_container("Attic","DustyChest","dusty_trunk","Dusty storage trunk",Room.DUSTY_STORAGE)
	_bind_container("Attic","DustyShelf","attic_cupboard","Attic cupboard",Room.DUSTY_STORAGE)
	_bind_container("Attic","WorkshopDesk","dusty_desk","Writing desk",Room.DUSTY_STORAGE)
	_bind_container("Attic","DustyDrawers","dusty_drawers","Storage drawers",Room.DUSTY_STORAGE)
	_bind_container("Attic","SecretArtifact","observatory_trunk","Observatory trunk",Room.ATTIC)
	_bind_container("Attic","ObservatoryDesk","artifact_attic","Observatory desk",Room.ATTIC)
	_bind_container("Attic","PaintingClue","painting_clue","Paper on the side table",Room.ATTIC)
	_bind_container("Attic","AtticBattery","battery_attic","Battery slot",Room.DUSTY_STORAGE)

func _imported(floor_name: String, path: String, title: String, center: Vector3, size: Vector3) -> Node3D:
	if !ResourceLoader.exists(path):
		return null
	var model := _fit(load(path),title,center,size)
	model.reparent(floor_props[floor_name])
	return model

func _prop_target(key: String,model: Node3D,center: Vector3,size: Vector3) -> void:
	_target(key,model,center,size)
	register_points[key] = center

func _place_thresholds() -> void:
	var ground := floor_props["Ground"] as Node3D
	var entry: Vector3 = floor_roots.Ground.get_node("EntryThreshold").position
	var entrance_frame := FRAME.instantiate() as Node3D
	ground.add_child(entrance_frame)
	entrance_frame.position = entry
	entrance_frame.rotation.y = PI
	front_leaf = DOOR.instantiate() as Node3D
	front_leaf.position = entry + Vector3(-.48,0,-.012)
	front_leaf.rotation.y = PI/2
	ground.add_child(front_leaf)
	_filter(front_leaf)
	finish.front_wall(ground,entry)
	infill = ground.get_node("FrontDoorInfill")
	infill.scale.z = .16
	infill.hide()
	infill_body = _box_body(ground,entry+Vector3.UP*1.058,Vector3(1.052,2.12,.18))
	infill.scale.y = .86
	infill_body.collision_layer = 0
	var frame := FRAME.instantiate() as Node3D
	frame.position = exit_center
	ground.add_child(frame)
	_filter(frame)
	door = DOOR.instantiate() as Node3D
	door.position = exit_center+Vector3(-.48,0,.018)
	ground.add_child(door)
	_filter(door)
	door_body = _box_body(door,Vector3(.48,1.04,0),Vector3(.96,2.08,.10))
	focus.register("exit",door,door_body)
	register_points["exit"] = exit_center+Vector3(0,1.35,.08)
	var keypad_at := exit_center+Vector3(.83,1.35,.132)
	var keypad := _imported("Ground",KEYPAD_PATH,"ExitKeypad",keypad_at,Vector3(.17,.27,.09))
	if !keypad:
		keypad = optional_prop(KEYPAD_PATH).instantiate()
		keypad.name = "ExitKeypad"
		ground.add_child(keypad)
		keypad.position = keypad_at
	if keypad:
		_prop_target("keypad",keypad,keypad_at+Vector3.FORWARD*(-.06),Vector3(.25,.28,.2))
	var entry_body := _box_body(front_leaf,Vector3(.48,1.04,0),Vector3(.96,2.08,.10))
	_add_hinge("front_door",front_leaf,entry_body,front_leaf.global_position,.96,true,0,PI/2)
	var exit_hinge := _add_hinge("exit",door,door_body,door.global_position,.96,false,0,-PI*.5)
	register_points["exit"] = exit_hinge.aim_point()
	_interior_door(ground,"CellarDoor","basement_door",Vector3(1.65,.008,-1.410),1.18,false,PI/2,0)
	_interior_door(ground,"BathroomDoor","bathroom_door",Vector3(1.65,.008,-9.965),1.02,true,PI/2,0)
	_interior_door(ground,"BedroomDoor","bedroom_door",Vector3(1.65,.008,-8.39),.99,true,-PI/2,0)
	_interior_door(ground,"StoreDoor","store_door",Vector3(.167,.008,-11.20),.99,true,0,PI/2)
	_place_exit_inscription(ground)

func _add_hinge(key: String, leaf: Node3D, body: StaticBody3D, at: Vector3, width: float, opened: bool,
		closed_angle: float, open_angle: float) -> HingedDoor:
	var hinge := HingedDoor.new()
	leaf.get_parent().add_child(hinge)
	hinge.global_position = at
	leaf.reparent(hinge,false)
	leaf.position = Vector3.ZERO
	leaf.rotation = Vector3.ZERO
	hinge.configure(leaf,body,width,opened,closed_angle,open_angle)
	focus.register(key,leaf,body)
	hinges[key] = hinge
	register_points[key] = hinge.aim_point()
	return hinge

func _interior_door(ground: Node3D, prop_name: String, key: String, at: Vector3, width: float, opened: bool,
		closed_angle: float, open_angle: float) -> void:
	var mount := ground.get_node("Hall/"+prop_name) as Node3D
	var visual := mount.get_node("Model") as Node3D
	var door_mesh := DOOR.instantiate() as Node3D
	visual.add_child(door_mesh)
	_filter(door_mesh)
	var hull := mount.get_node("Body") as StaticBody3D
	var collider := hull.get_node("Solid") as CollisionShape3D
	var leaf := Node3D.new()
	ground.add_child(leaf)
	visual.reparent(leaf,false)
	visual.position.x += width*.5
	hull.reparent(leaf,false)
	collider.position.x += width*.5
	_add_hinge(key,leaf,hull,to_global(at),width,opened,closed_angle,open_angle)
	mount.queue_free()

func _toggle_door(key: String) -> void:
	var hinge: HingedDoor = hinges[key]
	if !hinge.toggle(player,spirit if behaviour.is_hunting() else null):
		if !hinge.moving:
			_feedback("Step clear of the door.")
		return
	register_points[key] = hinge.aim_point(true)
	audio_cues.spatial(audio_cues.door_creak,hinge.global_position+Vector3.UP,-16.0)
	if key == "exit":
		door_open = hinge.opened

func _try_basement_door() -> void:
	if !basement_unlocked:
		if held_item != "basement_key":
			_feedback("Locked. Find the cellar key in a cupboard.")
			return
		_set_held("")
		basement_unlocked = true
		audio_cues.nearby(audio_cues.keypad_unlocked)
	_toggle_door("basement_door")

func _place_exit_inscription(ground: Node3D) -> void:
	var plate := Node3D.new()
	plate.name = "ExitInscription"
	plate.position = exit_center+Vector3(-1.12,1.48,.105)
	ground.add_child(plate)
	_prop_target("exit_inscription",plate,plate.global_position,Vector3(.96,.72,.035))
	var notice := _fit(CALENDAR,"ExitNotice",plate.global_position,Vector3(.48,.42,.035))
	notice.reparent(plate)

func _setup_house_lights() -> void:
	torch_lamp.position = to_local(torch_prop.global_position)+Vector3(.30,.77,0)
	torch_lamp.light_color = Color("ffe0a2")
	torch_lamp.light_energy = .85
	torch_lamp.omni_range = 6.0
	add_child(torch_lamp)
	safe_lamp.position = to_local(bathroom_zone.global_position)+Vector3.UP*.65
	safe_lamp.light_energy = .55
	safe_lamp.light_color = Color("dfb872")
	safe_lamp.omni_range = 2.35
	safe_lamp.shadow_enabled = true
	add_child(safe_lamp)
	safe_lamp.hide()
	var ward_shape := bathroom_ward.get_node("Solid") as CollisionShape3D
	var ward_size := (ward_shape.shape as BoxShape3D).size
	ward_clearance = AABB(-ward_size*.5,ward_size).grow(probe.radius+spirit.safe_margin)
	beam.light_energy = TORCH_ENERGY
	beam.light_color = Color("ffe4ba")
	beam.position = Vector3(-.13,-.11,-.11)
	beam.spot_angle = 34.0
	beam.spot_attenuation = 1.70
	beam.spot_angle_attenuation = 1.80
	# The moving first-person lights produced severe shadow acne on Compatibility.
	# Room fixtures still cast shadows before the outage.
	beam.shadow_enabled = false
	spill.light_color = Color("efcda4")
	spill.light_cull_mask = beam.light_cull_mask
	spill.light_energy = SPILL_ENERGY
	spill.spot_angle = 57.0
	spill.spot_range = 5.2
	spill.spot_attenuation = 2.0
	spill.spot_angle_attenuation = 1.75
	beam.add_child(spill)
	low_light.shadow_enabled = false
	low_light.light_energy = .43
	low_light.omni_range = 4.15
	hands.scale *= .88
	hands.position += Vector3(.018,-.125,-.155)
	hands_rest = hands.position

func _setup_hud_polish() -> void:
	hud.add_child(crosshair)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.color = Color(.95,.87,.71,.79)
	crosshair.anchor_left = .5
	crosshair.anchor_right = .5
	crosshair.anchor_top = .5
	crosshair.anchor_bottom = .5
	crosshair.offset_left = -1
	crosshair.offset_top = -1
	crosshair.offset_right = 1
	crosshair.offset_bottom = 1
	hud.add_child(carry_status)
	carry_status.position = Vector2(18,322)
	carry_status.add_theme_font_size_override("font_size",12)
	carry_status.add_theme_color_override("font_color",AMBER)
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
		if digit >= 0 and keypad_input.length()<CODE_LENGTH:
			keypad_message = ""
			keypad_input += str(digit)
			audio_cues.nearby(audio_cues.keypad_click)
			_draw_keypad()
		return
	if event is InputEventKey and event.pressed and !event.echo and event.keycode == KEY_ESCAPE:
		if !capture_started and !ended:
			get_viewport().set_input_as_handled()
			pause_menu.open()
			return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and !capture_started and !ended:
		player.rotate_y(-event.relative.x*.003*look_speed)
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*.003*look_speed,-1.38,1.38)
		return
	if event.is_action_pressed("use_mask") and !capture_started and !ended:
		if blackout and artifacts.activate_mask(_dark_time_left(),cycle):
			_mask_outline()
			mood.distort(.32,.72)
			audio_cues.nearby(audio_cues.artifact_activation)
		elif !blackout and artifacts.is_unsealed(Seal.MASK):
			_feedback("The Mask responds in darkness.")
		return
	if event.is_action_pressed("interact"):
		_interact(_interaction_target())
		return
	super._input(event)

func _submit_keypad() -> void:
	if keypad_input.length() != CODE_LENGTH:
		keypad_message = "Enter all three digits"
	elif keypad_input != containers.exit_code():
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
	keypad_value.text = "   ".join((keypad_input + "·".repeat(CODE_LENGTH-keypad_input.length())).split(""))

func _hide_keypad() -> void:
	keypad_open = false
	keypad_panel.hide()

func _open_exit() -> void:
	exit_unlocked = true
	_toggle_door("exit")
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
	if dropped_items.has(key):
		_take_drop(key)
		return
	if containers.slots.has(key):
		if containers.slots[key].resolved:
			return
		if moving_containers.has(key):
			moving_containers[key].set_open(true)
		focus.select("")
		audio_cues.spatial(audio_cues.container_open,to_global(register_points[key]))
		reading_area.anchor_top = .57
		inspection.inspect(key,containers.slots[key],containers.digits.get(containers.slots[key].item,""))
		return
	match key:
		"couch":
			if !opening.begin():
				return
			pizza.show()
			front_leaf.hide()
			var front: HingedDoor = hinges["front_door"]
			front.body.collision_layer = 0
			infill.show()
			infill_body.collision_layer = 1
			_feedback("The door vanished. Take the yellow torch.")
			audio_cues.cut_power()
			tv_audio.stop()
			tv_screen_material.set_shader_parameter("powered",false)
			audio_cues.detail(audio_cues.pizza_set_down,-15.0)
			audio_cues.spatial(audio_cues.disappearing_door,front_leaf.global_position+Vector3.UP)
			_play_opening_cue(house_power_cut_sample,-14.0)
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
			audio_cues.nearby(audio_cues.torch_return,-12.0)
			_update_light()
		"generator":
			if !_install_fuse():
				return
			if !_unseal_artifact(Seal.GENERATOR):
				return
			_consume(key)
			audio_cues.spatial(audio_cues.generator_panel,generator_art.global_position)
			audio_cues.detail(audio_cues.seal_touch,-17.0)
			generator_art.play(&"touch")
			_power_bathroom()
			_feedback("Generator online. The bathroom is protected.")
		"mount":
			if held_item == "painting" and artifacts.mount_painting():
				_set_held("")
				_mount_painting()
		"basement_door":
			_try_basement_door()
		"front_door","bathroom_door","bedroom_door","store_door":
			_toggle_door(key)
		"exit":
			if exit_unlocked:
				_toggle_door(key)
			else:
				_interact("keypad")
		"exit_inscription":
			inscription_read = true
			_refresh_clue_status()
			focus.select("")
			reading_area.anchor_top = 0.0
			inspection.read_inscription(EXIT_INSCRIPTION,containers.sequence_hint())
		"keypad":
			if delivered and !exit_unlocked:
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
	if ContainerManager.CLUES.has(item):
		_refresh_clue_status()
	if ContainerManager.CLUES.has(item) or item in ["note","painting_note"]:
		audio_cues.detail(audio_cues.paper_rustle,-18.0)
	match item:
		"mask":
			_unseal_artifact(Seal.MASK)
			audio_cues.detail(audio_cues.mask_lift,-12.0)
		"painting":
			_pick_up(item)
			floor_props.Attic.get_node("SacredPainting").hide()
			audio_cues.detail(audio_cues.painting_placement,-13.0)
		"basement_key","fuse_a","fuse_b":
			_pick_up(item)
		"wine":
			_unseal_artifact(Seal.WINE)
			audio_cues.detail(audio_cues.wine_lift,-12.0)
			_feedback("Your legs feel lighter. Its footsteps quicken.")
		"battery":
			_pick_up(item)
			if key == "battery_attic":
				floor_props.Attic.get_node("SpareCell").hide()

	if ContainerManager.CLUES.has(item) or ContainerManager.ARTIFACT_ROOMS.has(item) or item in ["note","painting_note"]:
		reading_area.anchor_top = 0.0
	inspection.inspect(key,containers.slots[key],containers.digits.get(containers.slots[key].item,""))
	inspection.artifact_art.touch(item in ["mask","wine"])

func _install_fuse() -> bool:
	if fuses_installed == 2:
		return true
	if held_item not in ["fuse_a","fuse_b"]:
		_feedback("Generator fuses   %d / 2" % fuses_installed)
		return false
	_set_held("")
	fuses_installed += 1
	audio_cues.detail(audio_cues.battery_insert,-16.0)
	if fuses_installed == 1:
		_feedback("Fuse fitted. One more needed.")
	return fuses_installed == 2

func _set_held(item: String) -> void:
	held_item = item
	artifacts.painting_carried = item == "painting"
	spare_count = int(item == "battery")
	carry_status.text = "" if item.is_empty() else "Carrying  ·  "+ContainerManager.LOOT[item].title

func _pick_up(item: String) -> void:
	if !held_item.is_empty():
		var dropped := ContainerManager.LOOT[held_item].title as String
		_drop_item(held_item)
		_feedback("Dropped  ·  "+dropped)
	_set_held(item)

func _drop_item(item: String) -> void:
	var at := player.global_position
	var ahead := -player.global_basis.z* .62
	var space := get_world_3d().direct_space_state
	var bounds := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.48,at+ahead+Vector3.UP*.48,1)
	if space.intersect_ray(bounds).is_empty():
		var down := PhysicsRayQueryParameters3D.create(at+ahead+Vector3.UP*.5,at+ahead-Vector3.UP*.65,1)
		var floor_hit := space.intersect_ray(down)
		if !floor_hit.is_empty() and floor_hit.normal.y > .58:
			at = floor_hit.position
	var pickup := Node3D.new()
	art.add_child(pickup)
	pickup.global_position = at
	var width := .26
	if item == "painting":
		pickup.add_child(Node3D.new())
		pickup.get_child(0).name = "Model"
		SealArt.place(pickup,"painting",Vector3.UP*.23,.0035,BaseMaterial3D.BILLBOARD_FIXED_Y)
	else:
		var key_model := item == "basement_key"
		var fuse_model := item in ["fuse_a","fuse_b"]
		var size := Vector3(.16,.03,.085) if key_model else Vector3(.048,.115,.048)
		if fuse_model:
			size = Vector3(.036,.075,.036)
		var visual := _fit(KEY_PROP if key_model else BATTERY_PROP,"DroppedProp",at+Vector3.UP*(size.y*.5+.012),size)
		visual.reparent(pickup)
	_prop_target("dropped_%d" % drop_count,pickup,at+Vector3.UP*.125,Vector3(width,.25,width))
	dropped_items["dropped_%d" % drop_count] = {"item":item,"node":pickup}
	drop_count += 1

func _take_drop(key: String) -> void:
	var drop: Dictionary = dropped_items[key]
	focus.select("")
	dropped_items.erase(key)
	focus.meshes.erase(key)
	register_points.erase(key)
	targets.erase(key)
	(drop.node as Node3D).queue_free()
	_pick_up(drop.item)
	audio_cues.detail(audio_cues.container_open,-17.0)

func _unseal_artifact(seal: ArtifactRun.Seal) -> bool:
	if !artifacts.unseal(seal):
		return false
	behaviour.escalate(1.0)
	mood.distort(.24,.47)
	if seal != Seal.GENERATOR:
		audio_cues.nearby(audio_cues.seal_touch,-18.0)
	return true

func _mount_painting() -> void:
	behaviour.escalate(2.6)
	var rest := painting_frame.position
	var tilt := painting_frame.rotation.z
	painting_frame.position += Vector3(-.045,.028,0)
	painting_frame.rotation.z += .05
	painting_frame.show()
	mounted_art.play(&"touch")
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
	var portrait_glow := OmniLight3D.new()
	portrait_glow.position = Vector3(0,.24,.29)
	portrait_glow.light_color = Color("e1aa5a")
	portrait_glow.light_energy = .38
	portrait_glow.omni_range = 1.45
	painting_frame.add_child(portrait_glow)
	var fade := create_tween()
	fade.tween_property(portrait_glow,"light_energy",0.0,1.75)
	fade.tween_callback(portrait_glow.queue_free)
	mood.distort(.95,1.02)
	audio_cues.spatial(audio_cues.painting_placement,painting_frame.global_position)
	_feedback("The frame settles. The house goes still.")

func _update_light() -> void:
	super._update_light()
	_update_torch_beam()
	if !delivered:
		main_env.ambient_light_energy = .34*brightness
	else:
		main_env.ambient_light_energy = (.029 if blackout else .017)*brightness
	low_light.light_energy = .43*brightness
	var artifact_tint := Color("77717a") if blackout else Color("e1d1b8")
	for sprite in [generator_art,attic_art,mounted_art]:
		sprite.modulate = artifact_tint
	curtain.color.a = clampf(blackout_opacity-(brightness-1.0)*.26,.21,.57)
	hands.visible = has_torch and !blackout
	torch_lamp.visible = !delivered
	for fixture in house_lights:
		fixture.visible = !delivered
	if !blackout:
		artifacts.tick_mask(0.0,false)
		_mask_outline()
	if blackout:
		_hide_keypad()
		inspection.close()
	if mood.environment != null:
		mood.lighting(blackout,curtain.color)

func _update_torch_beam() -> void:
	var torch_on := delivered and !blackout and (reduced_effects or !opening.torch_flickers_off())
	torch_glow.visible = torch_on and !has_torch
	beam.visible = torch_on and has_torch

func _play_opening_cue(sample: AudioStream, gain := -9.0) -> void:
	if sample != null:
		opening_audio.volume_db = gain
		opening_audio.stream = sample
		opening_audio.play()

func _opening_warning() -> void:
	behaviour.escalate(.7)
	if has_torch:
		audio_cues.nearby(audio_cues.torch_warning,-13.0)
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
	warned_this_cycle = false
	_set_blackout(false)
	audio_cues.nearby(audio_cues.torch_return)
	_feedback("The torch sputters back to life." if has_torch else "The surge passed. Find the yellow torch.")

func _set_blackout(active: bool) -> void:
	var was_hunting := behaviour.is_hunting()
	if active:
		behaviour.enter_darkness(opening.phase == DeliveryOpening.Phase.FIRST_ENCOUNTER)
		ghost_stride_left = HUNT_STEP_LENGTH * .5
		_clear_haunt_visual()
		flicker_left = 0.0
		light_return_glimpse = 0.0
	else:
		behaviour.leave_darkness()
		if was_hunting:
			light_return_glimpse = 1.0
	_set_hunt_contact(behaviour.is_hunting())
	super._set_blackout(active)
	if !active and mood.environment != null:
		mood.distort(.24,.45)
	if active and !behaviour.is_hunting():
		spirit.switch(Ghost.State.BACK_IDLE)
	_sync_ghost_visibility()

func _set_hunt_contact(enabled: bool) -> void:
	if enabled:
		player.collision_mask |= GHOST_LAYER
		spirit.collision_mask |= PLAYER_LAYER
	else:
		player.collision_mask &= ~GHOST_LAYER
		spirit.collision_mask &= ~PLAYER_LAYER

func _cycle(dt: float) -> void:
	if opening.phase != DeliveryOpening.Phase.COMPLETE:
		opening.advance(dt,torch_off_seconds)
		if opening.phase == DeliveryOpening.Phase.COUNTDOWN:
			_update_torch_beam()
		return
	if !has_torch:
		return
	if !blackout and !warned_this_cycle and remaining <= TORCH_WARNING_SECONDS:
		warned_this_cycle = true
		audio_cues.nearby(audio_cues.torch_flicker)
	var previous := blackout
	super._cycle(dt)
	if previous and !blackout:
		audio_cues.nearby(audio_cues.torch_return)
		warned_this_cycle = false
		if artifacts.painting_mounted:
			remaining = maxf(1.0,remaining-PAINTING_LIGHT_PENALTY)
		if spare_count > 0:
			if held_item == "battery":
				_set_held("")
			else:
				spare_count -= 1
			remaining += 2.5
			audio_cues.detail(audio_cues.battery_insert,-16.0)
		lit_cycle_duration = remaining
	elif !previous and blackout:
		audio_cues.nearby(audio_cues.torch_cut)

func _dark_time_left() -> float:
	if opening.phase == DeliveryOpening.Phase.FIRST_ENCOUNTER:
		return maxf(0.0,DeliveryOpening.FAILURE_AT+torch_off_seconds-opening.elapsed)
	return remaining

func _move_player(dt: float) -> void:
	var reading := keypad_open or inspection.visible
	var axis := Input.get_vector("walk_left","walk_right","walk_forward","walk_back") if !reading else Vector2.ZERO
	player_sprinting = !axis.is_zero_approx() and Input.is_action_pressed("sprint") and !exhausted
	stamina = clampf(stamina+(-dt/4.0 if player_sprinting else dt/6.0),0,1)
	if stamina <= .00001:
		exhausted = true
	elif stamina > .2500001:
		exhausted = false
	sprint_bar.value = stamina
	var walk_speed := (4.5 if player_sprinting else 3.0) * artifacts.player_speed_factor()
	var acceleration := 52.0 if axis.dot(stride_velocity) <= 0.0 else 34.0
	stride_velocity = Vector2.ZERO if reading else stride_velocity.move_toward(axis*walk_speed,dt*acceleration)
	var horizontal := player.basis*Vector3(stride_velocity.x,0,stride_velocity.y)
	_ground_move(player,horizontal,dt)

func _update_player_view(dt: float) -> void:
	var safe := _inside_safe(player.position)
	var pressure := (1.0-stamina)*.33
	if blackout and !safe:
		pressure += .41
		if behaviour.is_hunting():
			pressure += .44*(1.0-smoothstep(.9,8.0,player.position.distance_to(spirit.position)))
	if !safe and hit_grace_left > 0.0:
		pressure = maxf(pressure,.85*hit_grace_left/HIT_GRACE)
	var travel := player.get_position_delta().slide(Vector3.UP).length()
	var prior_step := int(player_view.stride_phase/PI)
	var impact := mood.hit_strength()
	var hit_roll := (-mood.hit_direction.x*.065 + mood.hit_direction.y*.032)*impact
	player_view.update(dt,camera,beam,travel,player_sprinting,minf(pressure,1.0),hit_roll,
		.12 if reduced_effects else .78)
	heart_status.modulate = Color.WHITE.lerp(Color("ff4e52"),impact)
	if player.is_on_floor() and travel > .007 and int(player_view.stride_phase/PI) != prior_step:
		var step_player := second_step_audio if _alternate_step else player_step_audio
		_alternate_step = !_alternate_step
		step_player.stream = footsteps.next_step(player,player_sprinting)
		step_player.volume_db = -17.0 if player_sprinting else (-23.0 if blackout else -20.0)
		step_player.play()
	_breath_delay = maxf(0.0,_breath_delay-dt)
	if stamina < .20 and travel > .007 and _breath_delay <= 0.0 and !audio_cues.courier_breath.is_empty():
		audio_cues.detail(audio_cues.courier_breath.pick_random(),-25.0)
		_breath_delay = randf_range(4.5,6.0)
	var motion := clampf(travel/dt/4.5,0.0,1.0)*.18 if !blackout else 0.0
	mood.tick(dt,motion,player_view.tension)

func _ground_move(body: CharacterBody3D,horizontal: Vector3,dt: float) -> void:
	var grounded := body.is_on_floor()
	var vertical := -.4 if grounded else body.velocity.y-floor_gravity*dt
	body.velocity = horizontal+Vector3.UP*vertical
	if body == spirit and grounded and !horizontal.is_zero_approx():
		var normal := body.get_floor_normal()
		if normal.y < .995:
			body.velocity = horizontal.slide(normal).normalized()*horizontal.length() - normal*.075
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
	if generator_audio.stream:
		generator_audio.play()
	else:
		audio_cues.power_at(generator_audio.global_position)

func _close_bathroom_route(closed: bool) -> void:
	spirit.set_collision_mask_value(BATHROOM_WARD_LAYER,closed)
	nav.set_point_disabled(BATHROOM_DOOR_POINT,closed)
	nav.set_point_disabled(BATHROOM_INSIDE_POINT,closed)

func _move_ghost(dt: float) -> void:
	if !delivered:
		return
	var origin := spirit.position
	if !behaviour.is_hunting():
		spirit.player.speed_scale = 1.0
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
		spirit.face(heading,dt,10.5)
		var base_speed := 2.05 if opening.phase == DeliveryOpening.Phase.FIRST_ENCOUNTER else GHOST_CHASE_SPEED
		var speed := base_speed + artifacts.ghost_speed_bonus()
		_ground_move(spirit,heading.normalized()*minf(speed,heading.length()/dt),dt)
		if _contact(spirit,player) and !protected_player:
			_take_ghost_hit()
			if capture_started:
				return
		var pace := spirit.get_position_delta().slide(Vector3.UP).length()/dt
		var playback := clampf(pace/GHOST_CHASE_SPEED,.70,1.20)
		spirit.player.speed_scale = move_toward(spirit.player.speed_scale,playback,dt*4.0)
		_ghost_steps(origin,true)
	elif ghost_leaving_bathroom:
		_walk_ghost_toward(guard_post,GHOST_RETREAT_SPEED,dt)
	elif (behaviour.state == GhostBehaviour.State.STALKING and opening.phase == DeliveryOpening.Phase.COMPLETE
			and light_return_glimpse <= 0.0 and !protected_player):
		_stalk(dt)
		_ghost_steps(origin,false)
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

func _ghost_steps(origin: Vector3, hunting: bool) -> void:
	var step_length := HUNT_STEP_LENGTH if hunting else STALK_STEP_LENGTH
	var travel := (spirit.position-origin).slide(Vector3.UP).length()
	if !spirit.is_on_floor() or travel < .001 or (painting_silence > 0.0 and !hunting):
		ghost_stride_left = minf(ghost_stride_left,step_length*.5)
		return
	ghost_stride_left -= travel
	if ghost_stride_left > 0.0:
		return
	ghost_stride_left += step_length
	# Leave the sound at the footfall instead of dragging its tail along with the ghost.
	step_audio.global_position = spirit.global_position + Vector3.UP*.08
	step_audio.stream = audio_cues.entity_footsteps if audio_cues.entity_footsteps else stalker.next_take(&"heel" if hunting else &"soft_sole")
	step_audio.volume_db = _ghost_step_gain(hunting)
	step_audio.play()

func _ghost_step_gain(hunting: bool) -> float:
	var gain := -2.0 if hunting else -10.0
	var source := spirit.global_position + Vector3.UP*.65
	var obstruction := PhysicsRayQueryParameters3D.create(camera.global_position,source,1 | (1 << (BATHROOM_WARD_LAYER-1)))
	if !get_world_3d().direct_space_state.intersect_ray(obstruction).is_empty():
		gain -= 10.0
	return gain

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

func _tick_basement_audio(dt: float) -> void:
	if player.position.y > BOTTOM + .36 or behaviour.is_hunting():
		return
	_drip_delay -= dt
	if _drip_delay <= 0.0:
		_drip_delay = randf_range(9.0,16.0)
		audio_cues.spatial(audio_cues.basement_drip,Vector3(-4.95,BOTTOM+1.8,-14.75),-21.0)

func _tick_horror(dt: float) -> void:
	if !delivered:
		return
	_tick_torch_damage(dt)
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
	var falter := flicker_left > 0.0 and fmod(flicker_left,.19) > .067 and !reduced_effects
	var dim := .48 if falter else 1.0
	if opening.phase == DeliveryOpening.Phase.COMPLETE and !blackout:
		dim *= lerpf(.71,1.0,smoothstep(0.0,TORCH_WARNING_SECONDS,remaining))
	if torch_damage_dip > 0.0:
		dim *= .84 if reduced_effects else .49
	beam.light_energy = TORCH_ENERGY*brightness*dim
	spill.light_energy = SPILL_ENERGY*brightness*dim
	_tick_painting_haunts(dt)
	_sync_ghost_visibility()

func _tick_torch_damage(dt: float) -> void:
	if hearts >= MAX_HEARTS or !has_torch or blackout:
		return
	torch_damage_delay -= dt
	torch_damage_dip = maxf(0.0,torch_damage_dip-dt)
	if torch_damage_delay <= 0.0:
		torch_damage_delay = randf_range(1.25,3.9)
		torch_damage_dip = randf_range(.09,.21)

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
			var bounds := header.get_node("Body/Solid") as CollisionShape3D
			var half := (bounds.shape as BoxShape3D).size.z*.5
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

func _refresh_hearts() -> void:
	heart_status.text = "♥ ".repeat(hearts) + "♡ ".repeat(MAX_HEARTS-hearts)

func _refresh_clue_status() -> void:
	var found := PackedStringArray()
	var order := containers.clue_order if inscription_read else ContainerManager.CLUES.keys()
	for clue in order:
		if containers.read_clues.has(clue):
			found.append("%s  %s" % [ContainerManager.CLUES[clue].symbol_name,containers.digits[clue]])
	clue_status.text = "\n".join(found)
	clue_status.visible = !found.is_empty()

func _take_ghost_hit() -> void:
	if hit_grace_left > 0.0 or capture_started or ended or _inside_safe(player.position):
		return
	hearts -= 1
	_refresh_hearts()
	if hearts == 0:
		_capture()
		return
	hit_grace_left = HIT_GRACE
	if hearts == 2:
		torch_damage_delay = .32
		player_view.knock_torch()
		var knock := .30 if reduced_effects else 1.0
		hands.position = hands_rest + Vector3(.13,-.16,.09)*knock
		create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(hands,"position",hands_rest,.46)
	if hearts == 1:
		mood.vision_injury = .55
	if opening.phase == DeliveryOpening.Phase.FIRST_ENCOUNTER:
		opening.end_encounter()
	else:
		remaining = torch_on_seconds
		lit_cycle_duration = remaining
		warned_this_cycle = false
		_set_blackout(false)
	var source := player.global_basis.inverse() * (spirit.global_position-player.global_position)
	mood.player_hit(Vector2(source.x,source.z).normalized())
	stalker.play_at(&"claw",spirit.global_position + Vector3.UP*.9,-12.0)

func _capture() -> void:
	heart_status.hide()
	clue_status.hide()
	player_step_audio.stop()
	second_step_audio.stop()
	generator_audio.stop()
	_clear_haunt_visual()
	haunt_audio.stop()
	distant_entity_audio.stop()
	opening_audio.stop()
	audio_cues.stop()
	mood.clear()
	torch_status.hide()
	crosshair.hide()
	carry_status.hide()
	audio_cues.nearby(audio_cues.capture_scream,-14.0)
	super._capture()

func _frame_scare(view: Camera3D) -> void:
	view.fov = 37
	view.position = Vector3(.02,1.385,1.06)
	view.look_at(Vector3(.015,1.27,.22))

func _escape() -> void:
	if ended:
		return
	heart_status.hide()
	clue_status.hide()
	player_step_audio.stop()
	second_step_audio.stop()
	generator_audio.stop()
	_clear_haunt_visual()
	haunt_audio.stop()
	step_audio.stop()
	distant_entity_audio.stop()
	opening_audio.stop()
	audio_cues.stop()
	mood.clear()
	torch_status.hide()
	crosshair.hide()
	carry_status.hide()
	_hide_keypad()
	inspection.close()
	super._escape()
	hint.hide()
	ending.finish(artifacts.seals_broken,artifacts.painting_mounted,reduced_effects)
	var cue := audio_cues.ending_completed if ending.outcome == DeliveryEnding.Outcome.COMPLETED else audio_cues.ending_cancelled
	audio_cues.nearby(cue)

func _setup_route() -> void:
	probe.radius = .254
	var nodes: Array[Vector3] = [
		# Ground-floor circulation, including the kitchen/living shortcut.
		Vector3(-.55,0,.78), Vector3(-.23,0,-.65), Vector3(.05,0,-2.15), Vector3(.08,0,-3.80),
		Vector3(.22,0,-5.45), Vector3(.52,0,-7.92), Vector3(.56,0,-8.78), Vector3(.60,0,-10.48),
		Vector3(-2.20,0,-5.91), Vector3(-2.79,0,-6.36), Vector3(-4.49,0,-6.70),
		Vector3(-4.52,0,-7.92), Vector3(-6.08,0,-8.48), Vector3(-6.08,0,-11.69),
		Vector3(2.17,0,-7.91),
		# The bathroom entry and inside points are disabled when the ward is powered.
		Vector3(1.65,0,-10.485), Vector3(2.32,0,-10.485), Vector3(3.17,0,-11.50),
		Vector3(-3.41,0,-12.35), Vector3(-3.38,0,-13.05), Vector3(-2.68,0,-8.35),
		Vector3(3.04,0,-7.83), Vector3(3.09,0,-5.22), Vector3(5.01,0,-5.245),
		Vector3(3.36,0,-8.12), Vector3(.69,0,-10.93), Vector3(.66,0,-11.66),
		# Both attic flights follow the slopes through the north landing.
		Vector3(-.917,0,-9.10), Vector3(-.917,.99,-10.775), Vector3(-.917,1.98,-12.87),
		Vector3(.731,1.98,-12.87), Vector3(.731,2.515,-10.775), Vector3(.731,STOREY,-8.88),
		# The west wing connects to dusty storage by the outside return.
		Vector3(-2.15,STOREY,-4.85), Vector3(-3.93,STOREY,-4.86), Vector3(-4.82,STOREY,-4.67),
		Vector3(-5.53,STOREY,-5.75), Vector3(-4.815,STOREY,-2.48), Vector3(-4.815,STOREY,-.30),
		Vector3(-.01,STOREY,-2.91), Vector3(-.28,STOREY,-.32), Vector3(2.20,STOREY,-4.85),
		Vector3(3.86,STOREY,-4.81), Vector3(3.48,STOREY,-5.66), Vector3(4.58,STOREY,-3.60),
		# Basement switchback and central hall.
		Vector3(1.67,0,-2.00), Vector3(3.49,-.73,-2.00), Vector3(5.55,-1.525,-2.00),
		Vector3(5.66,-1.525,-3.42), Vector3(3.61,-2.25,-3.42), Vector3(1.13,BOTTOM,-3.42),
		Vector3(.99,BOTTOM,-4.87), Vector3(.85,BOTTOM,-6.15), Vector3(-.28,BOTTOM,-9.82),
		Vector3(-3.68,BOTTOM,-10.27), Vector3(-5.32,BOTTOM,-14.12),
		Vector3(-5.28,BOTTOM,-15.55), Vector3(-4.90,BOTTOM,-6.33), Vector3(-2.4,BOTTOM,-6.20),
		Vector3(.64,BOTTOM,-13.53), Vector3(1.02,BOTTOM,-18.19), Vector3(1.02,BOTTOM+.18,-19.60),
		Vector3(5.70,BOTTOM,-10.30), Vector3(-1.95,BOTTOM,-17.45), Vector3(.75,0,-2.00),
		Vector3(-.55,0,-7.35), Vector3(.50,0,-4.70), Vector3(-3.52,0,-7.98),
		# Basement cache and attic side routes.
		Vector3(3.18,BOTTOM,-6.20), Vector3(5.05,BOTTOM,-6.20), Vector3(7.52,BOTTOM,-6.20),
		Vector3(7.52,BOTTOM,-9.54), Vector3(7.66,BOTTOM,-13.61), Vector3(4.77,BOTTOM,-13.54),
		Vector3(1.13,STOREY,.59), Vector3(-1.72,STOREY,.88), Vector3(-3.60,STOREY,-.30),
		Vector3(-2.35,STOREY,-.30), Vector3(.38,STOREY,-6.40), Vector3(.05,STOREY,-4.85),
		Vector3(-3.94,STOREY,-5.83), Vector3(5.22,STOREY,-5.35), Vector3(5.05,STOREY,-4.93),
		Vector3(-5.70,STOREY,-3.58), Vector3(-.01,STOREY,-1.84), Vector3(.21,STOREY,.52),
	]
	for index in nodes.size():
		nav.add_point(index,nodes[index])
	for edge in [
		[0,1],[1,2],[2,3],[3,66],[66,4],[4,5],[5,6],[6,7],[7,25],[25,26],
		[4,8],[8,9],[9,10],[10,11],[11,12],[12,13],[13,18],[18,19],
		[6,20],[20,67],[67,11],[5,65],[5,14],[14,21],[21,22],[22,23],[21,24],
		[7,15],[15,16],[16,17],
		[6,27],[27,28],[28,29],[29,30],[30,31],[31,32],[32,78],[78,79],
		[79,33],[33,34],[34,35],[35,36],[34,80],[35,83],[35,37],[37,38],[38,76],[76,77],[77,40],
		[79,39],[39,84],[84,40],[40,85],[85,74],[40,75],
		[79,41],[41,42],[42,43],[42,44],[42,82],[82,81],
		[2,64],[64,45],[45,46],[46,47],[47,48],[48,49],[49,50],
		[50,51],[51,52],[52,53],[53,54],[54,55],[55,56],[55,57],[57,58],[58,52],
		[53,59],[59,60],[60,61],[59,73],[53,62],[60,63],[52,68],[68,69],[69,70],[70,71],[71,72],[71,62],[62,73],
	]:
		nav.connect_points(edge[0],edge[1])

func _route_clear(from: Vector3, to: Vector3) -> bool:
	var ward_mask := spirit.collision_mask & (1 << (BATHROOM_WARD_LAYER-1))
	return _clear(from,to,1 | ward_mask)

func _route_target(goal: Vector3) -> Vector3:
	var corner := _attic_landing_target(goal)
	if corner.is_finite():
		return corner
	corner = _basement_landing_target(goal)
	if corner.is_finite():
		return corner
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
		if _walkable_link(spirit.position,route[index]):
			return route[index]
	return spirit.position

func _attic_landing_target(goal: Vector3) -> Vector3:
	var lower_lane := nav.get_point_position(29)
	var upper_lane := nav.get_point_position(30)
	var at := spirit.position
	if absf(at.y-lower_lane.y) > .25 or at.z < -13.56 or at.z > -12.22:
		return Vector3.INF
	if absf(goal.y-lower_lane.y) < .34:
		return Vector3.INF
	# Cross behind the center partition before entering the next flight.
	var destination := upper_lane if goal.y > lower_lane.y else lower_lane
	if absf(at.x-destination.x) < .085:
		return Vector3.INF
	if at.z > lower_lane.z+.13:
		return Vector3(at.x,lower_lane.y,lower_lane.z)
	return destination


func _basement_landing_target(goal: Vector3) -> Vector3:
	var upper := nav.get_point_position(47)
	var lower := nav.get_point_position(48)
	var at := spirit.position
	if at.x < 4.96 or absf(at.y-upper.y) > .29 or at.z < lower.z-.56 or at.z > upper.z+.56:
		return Vector3.INF
	if absf(goal.y-upper.y) < .32:
		return Vector3.INF
	# Stay on the landing until the entity lines up with the next flight.
	var destination := upper if goal.y > upper.y else lower
	if absf(at.z-destination.z) < .025:
		return Vector3.INF
	if at.x < 5.38:
		return upper if absf(at.z-upper.z) < absf(at.z-lower.z) else lower
	return destination


func _walkable_link(from: Vector3, to: Vector3) -> bool:
	if !_route_clear(from,to):
		return false
	if absf(from.y-to.y) < .18:
		return true
	# Keep raised waypoints on their flight. A clear line alone can pass beside or below a ramp.
	var space := get_world_3d().direct_space_state
	var heading := (to-from).slide(Vector3.UP).normalized()
	for fraction in [.25,.5,.75]:
		var sample := from.lerp(to,fraction)
		var down := PhysicsRayQueryParameters3D.create(sample+Vector3.UP*.32,sample-Vector3.UP*.36,1)
		var support := space.intersect_ray(down)
		if support.is_empty() or support.normal.y < .55:
			return false
		var incline: Vector3 = support.normal.slide(Vector3.UP)
		if incline.length_squared() > .05 and absf(incline.normalized().dot(heading)) < .82:
			return false
	return true

func _reachable(from: Vector3) -> int:
	var best := -1
	var distance := INF
	for index in nav.get_point_ids():
		if nav.is_point_disabled(index):
			continue
		var where := nav.get_point_position(index)
		var candidate := where.distance_squared_to(from)
		if absf(where.y-from.y)<1.65 and candidate < distance and _walkable_link(from,where):
			best = index
			distance = candidate
	return best

func _physics_process(dt: float) -> void:
	if capture_started or ended:
		return
	hit_grace_left = maxf(0.0,hit_grace_left-dt)
	_cycle(dt)
	_move_player(dt)
	if door_open and player.position.z < exit_center.z-.80 and absf(player.position.x-exit_center.x)<1.03 and absf(player.position.y)<.32:
		_escape()
		return
	if behaviour.is_hunting() and _contact(player,spirit) and !_inside_safe(player.position):
		_take_ghost_hit()
		if capture_started:
			return
	_move_ghost(dt)
	if capture_started:
		return
	artifacts.tick_mask(dt,blackout)
	_mask_outline()
	_tick_horror(dt)
	_tick_basement_audio(dt)
	_update_player_view(dt)
	crosshair.visible = !inspection.visible and !keypad_open
	carry_status.visible = !inspection.visible and !keypad_open
	var charge := remaining/maxf(lit_cycle_duration,.01)
	if opening.phase == DeliveryOpening.Phase.COUNTDOWN:
		charge = 1.0-opening.elapsed/DeliveryOpening.FAILURE_AT
	var mask_hint := ""
	if artifacts.is_unsealed(Seal.MASK):
		if sight_active:
			mask_hint = "Mask active"
		elif blackout:
			mask_hint = "F   Reveal entity" if artifacts.mask_ready(cycle) else "Mask spent"
		else:
			mask_hint = "Mask ready in blackout"
	var fading := remaining <= TORCH_WARNING_SECONDS and opening.phase == DeliveryOpening.Phase.COMPLETE
	if inspection.visible or keypad_open:
		torch_status.hide()
	else:
		torch_status.refresh(has_torch,blackout,charge,spare_count,mask_hint,fading)
	sprint_bar.visible = !blackout and !inspection.visible and !keypad_open and stamina < .999
	if blackout:
		return
	clue_time = maxf(0.0,clue_time-dt)
	if clue_time == 0.0:
		hint.modulate = Color.WHITE
	var target := _interaction_target()
	focus.select(target)
	objective.visible = !inspection.visible and !keypad_open
	objective.text = "Find the exit clues   %d / 3" % containers.read_clues.size()
	if delivered and has_torch and !basement_unlocked:
		objective.text = "Unlock the basement   /   Find a cupboard key"
		if held_item == "basement_key":
			objective.text = "Use the cellar key on the foyer stair door"
	if !delivered:
		objective.text = "Leave the pizza on the living room couch"
	elif !has_torch:
		objective.text = "Take the yellow torch"
	if exit_unlocked:
		objective.text = "Leave through the kitchen back door"
	if _inside_safe(player.position):
		objective.text = "Bathroom   /   Protected"
	hint.visible = !inspection.visible and !keypad_open and (!target.is_empty() or clue_time>0)
	hint.text = clue_text if clue_time>0 else ""
	if clue_time > 0.0:
		return
	if containers.slots.has(target):
		hint.text = "E   Search"
	elif dropped_items.has(target):
		hint.text = "E   Take "+ContainerManager.LOOT[dropped_items[target].item].title
	elif hinges.has(target) and (target != "exit" or exit_unlocked):
		var hinge: HingedDoor = hinges[target]
		hint.text = "E   Close door" if hinge.opened else "E   Open door"
		if target == "basement_door" and !basement_unlocked:
			hint.text = "E   Unlock cellar" if held_item == "basement_key" else "E   Check cellar door"
	elif !target.is_empty():
		var prompt := {
			"torch":"Take torch", "couch":"Leave pizza", "generator":"Insert fuse   %d / 2" % fuses_installed,
			"mount":"Hang painting", "exit":"Use keypad", "keypad":"Use keypad",
			"exit_inscription":"Read the inscription",
		}
		hint.text = "E   " + prompt.get(target,"")
	status.hide()
	cut_bar.hide()

func _interaction_target() -> String:
	if blackout or capture_started or ended or inspection.visible or keypad_open:
		return ""
	var target := _aim()
	if (target == "couch" and delivered) or (target == "torch" and !delivered):
		return ""
	if target == "generator" and artifacts.is_unsealed(Seal.GENERATOR):
		return ""
	if target == "mount" and !artifacts.painting_carried:
		return ""
	if target == "exit_inscription" and inscription_read:
		return ""
	if target == "keypad" and exit_unlocked:
		return ""
	if target == "front_door" and delivered:
		return ""
	if containers.slots.has(target) and containers.slots[target].resolved:
		return ""
	return target
