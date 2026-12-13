extends SceneTree

const Opening = preload("res://layout/DeliveryOpening.gd")
const Containers = preload("res://interaction/ContainerManager.gd")
const ArtifactRun = preload("res://layout/ArtifactRun.gd")
const Haunts = preload("res://layout/PaintingHaunts.gd")
const Behaviour = preload("res://layout/GhostBehaviour.gd")
const Ending = preload("res://layout/DeliveryEnding.gd")
const Seal = ArtifactRun.Seal
const MASK_SEAL := 1 << Seal.MASK
const WINE_SEAL := 1 << Seal.WINE
const GENERATOR_SEAL := 1 << Seal.GENERATOR
const ALL_SEALS := GENERATOR_SEAL | MASK_SEAL | WINE_SEAL
const CONTAINER_SEALS := {"mask": MASK_SEAL, "wine": WINE_SEAL}

var game
var rendered := false
var seals_to_use := ALL_SEALS

func _initialize() -> void:
	call_deferred("run")

func require(check: bool,message: String) -> bool:
	if !check:
		printerr("FAIL ",message," player=",game.player.position," ghost=",game.spirit.position," aim=",game._aim())
		quit(1)
	return check

func key(code: Key,down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)

func move(goal: Vector3,label: String) -> bool:
	for frame in 255:
		var at: Vector3 = game.player.position
		if game.escaped or (Vector2(at.x,at.z).distance_to(Vector2(goal.x,goal.z))<.1 and absf(at.y-goal.y)<.23):
			Input.action_release("walk_forward")
			Input.action_release("walk_back")
			return true
		if game.capture_started:
			break
		if Vector2(at.x,at.z).distance_to(Vector2(goal.x,goal.z))>.015:
			game.player.look_at(Vector3(goal.x,at.y,goal.z))
		Input.action_press("walk_forward")
		await physics_frame
	Input.action_release("walk_forward")
	Input.action_release("walk_back")
	return require(false,label+" approaching "+str(goal))

func route(points: Array,label: String) -> bool:
	for goal in points:
		if !await move(goal,label):
			return false
	return true

func use(key_name: String) -> bool:
	var point: Vector3 = game.register_points[key_name]
	game.camera.look_at(point)
	await physics_frame
	if !require(game._aim()==key_name,"aim expected "+key_name):
		return false
	tap(KEY_E)
	if key_name == "couch" and !require(game.pizza.visible and !game.front_leaf.visible and game.infill.visible
		and !game.torch_lamp.visible and is_equal_approx(game.main_env.ambient_light_energy,.012) and game.opening.elapsed == 0.0,
		"pizza placement, front door closure and power cut did not happen on the same input (ambient %.8f, elapsed %.8f)" %
		[game.main_env.ambient_light_energy,game.opening.elapsed]):
		return false
	game.camera.rotation = Vector3.ZERO
	await physics_frame
	await physics_frame
	return true

func wait_frames(count: int) -> void:
	for frame in count:
		await physics_frame

func clear_ray(a: Vector3,b: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(a,b,1,[game.player.get_rid()])
	return game.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func deliver() -> bool:
	if !await route([Vector3(0,0,-7.92),Vector3(-3.06,0,-7.92),Vector3(-3.06,0,-5.10)],"porch to living room couch"):
		return false
	return await use("couch")

func verify_opening(with_late_pickup: bool) -> bool:
	var warnings: Array[float] = []
	var failures: Array[float] = []
	var recoveries: Array[float] = []
	game.opening.warning_started.connect(func(): warnings.append(game.opening.elapsed))
	game.opening.failure_started.connect(func(): failures.append(game.opening.elapsed))
	game.opening.torch_restored.connect(func(): recoveries.append(game.opening.elapsed))
	if !require(game.opening.phase == Opening.Phase.COUNTDOWN and game.opening.elapsed < .1 and !game.torch_lamp.visible,
		"delivery did not cut house lights and start the clock together"):
		return false
	game.spare_count = 2
	game._interact("couch")
	game._interact("keypad")
	if !require(!game.keypad_open and !game.door_open and !game.opening.begin(),"opening can be skipped or started again"):
		return false
	if !await route([Vector3(-3.06,0,-7.92),Vector3(0,0,-7.92),Vector3(-.43,0,-3.12)],"opening across rooms"):
		return false
	var before_pause: float = game.opening.elapsed
	paused = true
	await wait_frames(36)
	paused = false
	if !require(game.opening.elapsed == before_pause and before_pause > 1.0,
		"clock ran while paused or reset between rooms"):
		return false
	for frame in 3600:
		if game.opening.elapsed >= 54.15:
			break
		await physics_frame
	if with_late_pickup:
		var before_pickup: float = game.opening.elapsed
		if !await use("torch") or !require(game.has_torch and game.opening.elapsed >= before_pickup and game.beam.visible,
			"late torch pickup reset the opening clock"):
			return false
		if !require(game.torch_status.visible and game.torch_status.gauge.value < .2
			and game.torch_status.caption.text.contains("2 cells"),"torch HUD did not reflect opening charge and spares"):
			return false
	if !await move(Vector3(.24,0,-.72),"opening encounter vantage point"):
		return false
	var saw_flicker := false
	var previous_elapsed: float = game.opening.elapsed
	for frame in 420:
		if game.opening.phase == Opening.Phase.FIRST_ENCOUNTER:
			break
		if !require(!game.blackout and game.cycle == 0,"the repeat cycle started before the first failure"):
			return false
		saw_flicker = saw_flicker or (with_late_pickup and !game.beam.visible)
		previous_elapsed = game.opening.elapsed
		await physics_frame
	if !require(warnings.size() == 1 and absf(warnings[0]-55.0) < .017 and failures.size() == 1
		and previous_elapsed < 60.0 and absf(failures[0]-60.0) < .000001 and game.cycle == 1
		and game.blackout and game.behaviour.is_hunting() and !game.beam.visible and !game.torch_glow.visible
		and (!with_late_pickup or saw_flicker) and game.spare_count == 2 and is_equal_approx(game.behaviour.aggression,1.4),
		"first failure, warning, flicker, or exact 60-second boundary"):
		return false
	if !require(game.torch_status.visible == with_late_pickup and (not with_late_pickup or
		(game.torch_status.gauge.value == 0 and game.torch_status.caption.text.contains("Torch off"))),"torch HUD during blackout"):
		return false
	var chase_origin: Vector3 = game.last_seen
	await wait_frames(90)
	if !require(game.blackout and game.spirit.position.distance_to(chase_origin)>1.0,
		"the scripted encounter did not start a chase"):
		return false
	for frame in 250:
		if game.opening.phase == Opening.Phase.COMPLETE:
			break
		await physics_frame
	if !require(recoveries.size() == 1 and absf(recoveries[0]-64.0)<.017 and !game.blackout and !game.ended
		and game.beam.visible == with_late_pickup and game.spare_count == 2 and game.clue_text.contains("torch"),
		"opening failed to restore torch functionality with spares intact"):
		return false
	if !with_late_pickup:
		if !await move(Vector3(-.43,0,-3.12),"torch after first encounter") or !await use("torch"):
			return false
		if !require(game.beam.visible and failures.size() == 1,"torch unusable after encountering without it"):
			return false
	# Trigger a normal cycle from the same protected distance, leaving the scripted state alone.
	if with_late_pickup:
		game.remaining = .01
		game.spirit.position = Vector3(.35,.02,-11.6)
		await wait_frames(30)
		if !require(game.blackout and !game.behaviour.is_hunting(),"every blackout restarted the hunt"):
			return false
		await wait_frames(220)
		if !require(failures.size() == 1 and recoveries.size() == 1 and game.cycle == 2
			and !game.blackout and game.spare_count == 1 and game.remaining > game.torch_on_seconds,
			"scripted failure repeated or the standard battery cycle failed"):
			return false
	game.spare_count = 0
	game.remaining = 300
	print("PASS 60-second opening, pause, first pursuit, and recovery %s" % ("with late torch pickup and a spare cell" if with_late_pickup else "without picking up the torch"))
	return true

func hall_wall_closed() -> bool:
	for z in [-5.57,-4.37]:
		if clear_ray(Vector3(.8,1.4,z),Vector3(2.4,1.4,z)):
			return false
	return true

func check_dependencies(scene_path: String) -> bool:
	var pending: Array[String] = [scene_path,game.KEYPAD_PATH,game.BOTTLES_PATH]
	for model in game.furnishings.MODELS.values():
		pending.append(model)
	var literal_path := RegEx.create_from_string("\"(res://[^\"\\r\\n]+)\"")
	var checked := {}
	while !pending.is_empty():
		var path: String = pending.pop_back()
		if checked.has(path):
			continue
		if !ResourceLoader.exists(path) and (path.begins_with("res://assets/escape/doors/") or path.ends_with("SurvivorHands.glb")):
			if path == game.KEYPAD_PATH and !require(game.floor_props["Ground"].has_node("ExitKeypad"),"fallback keypad missing"):
				return false
			continue
		if !require(ResourceLoader.exists(path),"missing startup dependency " + path):
			return false
		checked[path] = true
		if path.ends_with(".gd") and FileAccess.file_exists(path):
			for reference in literal_path.search_all(FileAccess.get_file_as_string(path)):
				var literal := reference.get_string(1)
				if !literal.ends_with("/"):
					pending.append(literal)
		for dependency in ResourceLoader.get_dependencies(path):
			var parts := dependency.split("::")
			var child := parts[-1]
			if child.begins_with("uid://"):
				var uid := ResourceUID.text_to_id(child)
				if !require(ResourceUID.has_id(uid),"unresolved dependency %s in %s" % [child,path]):
					return false
				child = ResourceUID.get_id_path(uid)
			if child.begins_with("res://"):
				pending.append(child)
	print("PASS active scene and %d resource references" % (checked.size()-1))
	return true

func check_loot_seeds() -> bool:
	var ticket: Dictionary = Containers.CLUES["ticket"]
	var playbill: Dictionary = Containers.CLUES["playbill"]
	var receipt: Dictionary = Containers.CLUES["receipt"]
	if !require(ticket.symbol_name == "Envelope" and ticket.rooms == Containers.BASEMENT_ROOMS
		and playbill.symbol_name == "Crescent" and playbill.rooms == [Containers.Room.DUSTY_STORAGE]
		and receipt.symbol_name == "Eye" and receipt.rooms == [Containers.Room.MASTER_BEDROOM],
		"a document has the wrong digit, symbol or eligible room"):
		return false
	var rng := RandomNumberGenerator.new()
	var possible_slots := {}
	var artifact_rooms := {}
	for trial_seed in range(256):
		rng.seed = trial_seed
		game.containers.populate(rng)
		var clue_slots := {}
		var empty := 0
		var counts := {}
		for id in game.containers.slots:
			var slot: Dictionary = game.containers.slots[id]
			var item: String = slot.item
			counts[item] = counts.get(item,0)+1
			if item.is_empty():
				empty += 1
			elif Containers.CLUES.has(item):
				if !require(slot.room in Containers.CLUES[item].rooms and !clue_slots.has(item) and game.register_points.has(id),
					"duplicate, misplaced, or unregistered clue in seed %d" % trial_seed):
					return false
				clue_slots[item] = id
				possible_slots[id] = true
			elif Containers.ARTIFACT_ROOMS.has(item):
				if !require(slot.room in Containers.ARTIFACT_ROOMS[item] and game.register_points.has(id),
					"artifact placed outside an allowed or registered container"):
					return false
				artifact_rooms[[item,slot.room]] = true
		if !require(clue_slots.size() == 3 and empty > 0 and counts.get("mask") == 1 and counts.get("wine") == 1
			and counts.get("painting") == 1 and counts.get("battery") == 3 and counts.get("note") == 1,
			"invalid loot distribution in seed %d" % trial_seed):
			return false
	for id in game.containers.slots:
		var is_clue_room: bool = game.containers.slots[id].room in [Containers.Room.MASTER_BEDROOM,Containers.Room.DUSTY_STORAGE] + Containers.BASEMENT_ROOMS
		if is_clue_room and !require(possible_slots.has(id),
			"an eligible container never rolled its clue: " + id):
			return false
	for item in Containers.ARTIFACT_ROOMS:
		for room in Containers.ARTIFACT_ROOMS[item]:
			if !require(artifact_rooms.has([item,room]),"artifact never appeared in an allowed room"):
				return false
	var generator_count := 0
	for floor in game.floor_props.values():
		for prop in floor.get_children():
			if prop.get_meta("model","") == "Electric generator - hatch not included":
				generator_count += 1
	if !require(generator_count == 1 and game.register_points.has("generator")
		and game.register_points["generator"].y < -2.0,"generator is missing, duplicated or outside the basement"):
		return false
	rng.seed = 427
	game.containers.populate(rng)
	print("PASS 256 loot seeds across %d clue locations, all artifact rooms, and one fixed generator" % possible_slots.size())
	return true

func check_seal_matrix() -> bool:
	for bits in range(8):
		for painting in range(3):
			var run := ArtifactRun.new()
			var expected := 0
			if !require(!run.mount_painting() and !run.activate_mask(4.0,1),"artifact use before finding the item"):
				return false
			for seal in [Seal.GENERATOR,Seal.MASK,Seal.WINE]:
				if bits & (1 << seal):
					expected += 1
					if !require(run.unseal(seal) and !run.unseal(seal),"a sealed artifact is reusable"):
						return false
			if painting > 0:
				if !require(run.carry_painting() and !run.carry_painting(),"painting was collected twice"):
					return false
			if painting == 2:
				if !require(run.mount_painting() and !run.mount_painting() and !run.carry_painting(),"painting was mounted or picked up twice"):
					return false
			var drank := (bits & (1 << Seal.WINE)) != 0
			if !require(run.seals_broken == expected and run.player_speed_factor() == (1.25 if drank else 1.0)
				and run.ghost_speed_bonus() == (.5 if drank else 0.0),"seal count or movement effects were incorrect for combination %d" % bits):
				return false
			var card := Ending.new()
			root.add_child(card)
			card.finish(run.seals_broken)
			var completed := bits in [3,5,6,7]
			var correct := card.outcome == (Ending.Outcome.COMPLETED if completed else Ending.Outcome.CANCELLED)
			correct = correct and card.heading.text == ("DELIVERY COMPLETED" if completed else "DELIVERY CANCELLED")
			card.finish(0 if completed else 3)
			correct = correct and card.outcome == (Ending.Outcome.COMPLETED if completed else Ending.Outcome.CANCELLED)
			card.free()
			if !require(correct,"wrong or replaceable ending for seals %d and painting state %d" % [bits,painting]):
				return false
	print("PASS all eight seal combinations and both endings with the Painting untouched, carried, and mounted")
	return true

func check_horror_progression() -> bool:
	var quiet := Behaviour.new()
	quiet.enter_darkness(false)
	if !require(quiet.state == Behaviour.State.OBSERVATION,"observation became a hunt too early"):
		return false
	quiet.advance(Behaviour.STALK_AFTER,false)
	if !require(quiet.state == Behaviour.State.STALKING,"observation never progressed to stalking"):
		return false
	quiet.enter_darkness(false)
	if !require(quiet.is_hunting(),"eligible blackout failed to start a hunt"):
		return false
	quiet.leave_darkness()
	var calm_recovery := quiet.recovery_left
	quiet.advance(6.0,false)
	quiet.enter_darkness(false)
	if !require(!quiet.is_hunting(),"hunt repeated before recovery finished"):
		return false
	quiet.advance(calm_recovery,false)
	quiet.enter_darkness(false)
	if !require(quiet.is_hunting(),"hunt failed to return after recovery"):
		return false
	var provoked := Behaviour.new()
	provoked.escalate(2.6)
	if !require(provoked.state == Behaviour.State.STALKING,"aggression did not advance observation"):
		return false
	provoked.enter_darkness(true)
	provoked.leave_darkness()
	if !require(provoked.recovery_left < calm_recovery,"aggression did not shorten hunt recovery"):
		return false
	provoked.escalate(8.0)
	provoked._rng.seed = 427
	var previous := Behaviour.Cue.NONE
	var cues := {}
	for tick in 420:
		var cue := provoked.advance(.5,true)
		if cue == Behaviour.Cue.NONE:
			continue
		if !require(cue != previous,"the same stalking cue played twice in succession"):
			return false
		previous = cue
		cues[cue] = true
	if !require(cues.has_all([Behaviour.Cue.DOORWAY,Behaviour.Cue.GLIMPSE,Behaviour.Cue.BEHIND,Behaviour.Cue.FLICKER]),
		"high aggression did not vary stalking cues"):
		return false
	print("PASS observation, stalking, vulnerability-gated hunting, and aggression-dependent recovery")
	return true

func search(id: String, stand: Vector3) -> bool:
	if !await move(stand,"search " + id) or !await use(id):
		return false
	if !require(game.inspection.visible and game.inspection.active_id == id,"container did not open: " + id):
		return false
	var item: String = game.containers.slots[id].item
	var battery_count: int = game.spare_count
	if CONTAINER_SEALS.has(item) and (seals_to_use & CONTAINER_SEALS[item]) == 0:
		tap(KEY_ESCAPE)
		return require(!game.inspection.visible and !game.containers.slots[id].resolved,"skipping an artifact unsealed it")
	if item.is_empty():
		if !require(game.inspection.detail.text.contains("Nothing useful"),"empty result missing"):
			return false
	else:
		if Containers.CLUES.has(item) and !require(!game.containers.read_clues.has(item) and !game.inspection.mark.visible
			and !game.clue_status.text.contains(Containers.CLUES[item].symbol_name)
			and game.inspection.get_theme_stylebox("panel") == game.inspection.paper,"opening revealed or failed to show the document"):
			return false
		tap(KEY_E)
		if !require(game.inspection.visible and game.containers.slots[id].resolved,"item did not resolve: "+item):
			return false
		if Containers.CLUES.has(item):
			var clue: Dictionary = Containers.CLUES[item]
			if !require(game.containers.read_clues.has(item) and game.inspection.primary.text == clue.title
				and game.inspection.mark.visible and game.inspection.mark.text == "%s  %s  /  %s" % [clue.symbol,clue.symbol_name,game.containers.digits[item]],
				"document missing title, symbol, or digit"):
				return false
			var corner_row := "%s  %s" % [clue.symbol_name,game.containers.digits[item]]
			var displayed: PackedStringArray = game.clue_status.text.split("\n",false)
			if !require(game.clue_status.visible and corner_row in displayed and displayed.size() == game.containers.read_clues.size(),
				"corner display omitted or exposed an unread clue"):
				return false
		elif Containers.ARTIFACT_ROOMS.has(item):
			if !require(game.inspection.get_theme_stylebox("panel") == game.inspection.artifact_panel
				and game.inspection.mark.visible and game.inspection.mark.text == ("Painting carried" if item == "painting" else "Seal broken"),
				"artifact inspection did not distinguish collection from unsealing"):
				return false
	tap(KEY_E)
	if !require(!game.inspection.visible and game.spare_count == battery_count + (1 if item == "battery" else 0),
		"inspection failed to close or duplicated its reward"):
		return false
	if Containers.CLUES.has(item):
		var read_count: int = game.containers.read_clues.size()
		if !await use(id) or !require(game.inspection.mark.visible and game.inspection.mark.text.contains(Containers.CLUES[item].symbol_name),
			"previously read document was unavailable"):
			return false
		tap(KEY_ESCAPE)
		if !require(!game.inspection.visible and game.containers.read_clues.size() == read_count,
			"reopening the document changed clue progress"):
			return false
	return true

func main_playthrough(selected_seals := ALL_SEALS) -> bool:
	seals_to_use = selected_seals
	if !await deliver():
		return false
	if !require(game.delivered and game.infill.visible and !game.front_leaf.visible and game.pizza.visible,
		"delivery state or disappearing door"):
		return false
	if !require(!clear_ray(Vector3(0,1.55,-.8),Vector3(0,1.55,1.4)),"front wall collision"):
		return false
	if !await verify_opening(true):
		return false
	# Geometry verification uses time to walk and inspect each branch. The
	# pursuit test below runs real darkness and real CharacterBody3D movement.
	game.remaining = 300
	if !await route([Vector3(0,0,-7.92),Vector3(-2.53,0,-7.92),Vector3(-3.12,0,-7.92),
		Vector3(-3.12,0,-10.5),Vector3(-2.53,0,-10.73)],"living and kitchen"):
		return false
	if !await search("kitchen_cupboard",Vector3(-6.08,0,-10.24)):
		return false
	if !await move(Vector3(-2.64,0,-10.21),"kitchen cupboard return"):
		return false
	if !await route([Vector3(-2.63,0,-12.02),Vector3(-.66,0,-12.02),Vector3(-.65,0,-11.03),Vector3(.83,0,-11.02),Vector3(.83,0,-12.76),
		Vector3(2.38,0,-12.77)],"bath access"):
		return false
	if !require(!game._inside_safe(game.player.position),"bathroom protected before generator"):
		return false
	if !await route([Vector3(.83,0,-12.76),Vector3(.78,0,-11.7),Vector3(.71,0,-9.27),
		Vector3(2.65,0,-9.27)],"master bedroom"):
		return false
	if !await search("bedroom_table",Vector3(3.74,0,-10.4)):
		return false
	if !await route([Vector3(3.81,0,-8.68),Vector3(6.8,0,-8.68)],"wardrobe approach") or !await search("bedroom_wardrobe",Vector3(6.86,0,-8.67)):
		return false
	if !await search("bedroom_drawers",Vector3(4.23,0,-8.08)):
		return false
	if !await route([Vector3(2.65,0,-9.27),Vector3(.66,0,-9.27)],"return to hall"):
		return false
	if !await route([Vector3(-.70,0,-11.66),Vector3(-.70,3.05,-16.96),
		Vector3(.83,3.05,-16.95),Vector3(.84,3.05,-10.93),
		Vector3(.56,3.05,-9.23),Vector3(-2.19,3.05,-9.23)],"upstairs route and landings"):
		return false
	if !await search("rafter_trunk",Vector3(-2.43,3.05,-8.6)):
		return false
	if !await route([Vector3(-2.19,3.05,-9.23),Vector3(.56,3.05,-9.23),
		Vector3(2.55,3.05,-9.23),Vector3(2.59,3.05,-10.41)],"upstairs route and landings"):
		return false
	if !await search("artifact_attic",Vector3(2.61,3.05,-10.41)):
		return false
	if !await route([Vector3(2.59,3.05,-9.27),Vector3(4.77,3.05,-9.7)],"second attic battery"):
		return false
	if !await search("battery_attic_spare",Vector3(4.77,3.05,-9.7)):
		return false
	if !await search("secret_boxes",Vector3(4.87,3.05,-10.66)):
		return false
	if !await search("secret_drawers",Vector3(5.09,3.05,-8.58)):
		return false
	if !await search("battery_attic",Vector3(3.03,3.05,-8.37)):
		return false
	if !await route([Vector3(2.57,3.05,-9.23),Vector3(.65,3.05,-9.23)],"attic dusty storage"):
		return false
	if !await search("dusty_bookshelf",Vector3(.72,3.05,-10.93)):
		return false
	if !await search("dusty_boxes",Vector3(.12,3.05,-6.37)):
		return false
	if !await search("dusty_trunk",Vector3(.7,3.05,-5.75)):
		return false
	if !await route([Vector3(.82,3.05,-16.94),Vector3(-.70,3.05,-16.94),Vector3(-.70,0,-11.81),
		Vector3(-.70,0,-10.73),Vector3(.86,0,-10.73),Vector3(.86,0,-11.81),Vector3(.86,-3.05,-17.01),
		Vector3(.85,-3.05,-20.86),Vector3(-2.20,-3.05,-20.86),Vector3(-3.37,-3.05,-21.01)],"both descending flights"):
		return false
	if !await search("fuse",Vector3(-3.37,-3.05,-21.01)):
		return false
	if !await search("cellar_files",Vector3(-3.17,-3.05,-19.67)):
		return false
	if !await move(Vector3(-3.37,-3.05,-21.01),"back from filing cabinet"):
		return false
	if !await route([Vector3(-2.2,-3.05,-20.87),Vector3(.25,-3.05,-20.87),Vector3(.85,-3.05,-19.5),
		Vector3(2.88,-3.05,-18.62)],"cellar storage"):
		return false
	if !await search("artifact_cellar",Vector3(2.88,-3.05,-18.62)):
		return false
	if !await search("battery_cellar",Vector3(2.16,-3.05,-17.75)):
		return false
	if !await search("cellar_boxes",Vector3(.84,-3.05,-17.69)):
		return false
	if !await route([Vector3(.75,-3.05,-19.5),Vector3(.75,-3.05,-21.66),Vector3(2.16,-3.05,-21.66)],"cellar shelves"):
		return false
	if !await search("cellar_shelves",Vector3(2.65,-3.05,-22.05)):
		return false
	if (selected_seals & GENERATOR_SEAL) == 0:
		var expected := int((selected_seals & MASK_SEAL) != 0) + int((selected_seals & WINE_SEAL) != 0)
		return require(game.artifacts.seals_broken == expected and game.artifacts.painting_carried and game.containers.has_all_clues(),
			"the replay did not find the three documents and only the selected sealed items")
	if !await route([Vector3(2.16,-3.05,-21.66),
		Vector3(2.16,-3.05,-24.12)],"generator alcove"):
		return false
	# Power up while the ghost is already inside, as a player can leave it there between cycles.
	game.spirit.position = Vector3(4.04,.02,-13.20)
	if !await use("generator") or !require(game.artifacts.seals_broken == 3 and game.artifacts.painting_carried
		and hall_wall_closed() and game.containers.has_all_clues() and game.ghost_leaving_bathroom
		and is_equal_approx(game.behaviour.aggression,4.4),
		"generator, artifacts, required documents or safe egress"):
		return false
	await wait_frames(320)
	if !require(!game.ghost_leaving_bathroom and !game._in_bathroom(game.spirit.position)
		and !game._route_clear(Vector3(.86,0,-12.78),Vector3(2.35,0,-12.78)),"ghost did not exit and close the powered ward"):
		return false
	game._interact("generator")
	if !require(game.artifacts.seals_broken == 3,"repeat generator interaction counted a fourth seal"):
		return false
	if !await route([Vector3(2.16,-3.05,-21.66),Vector3(.84,-3.05,-21.66),Vector3(.86,-3.05,-17.02),
		Vector3(.86,0,-11.83),Vector3(.65,0,-9.27),Vector3(2.59,0,-9.27)],"cellar ascent to master bedroom"):
		return false
	if !require(!game._inside_safe(game.player.position),"bedroom incorrectly protected"):
		return false
	if !await route([Vector3(.83,0,-9.27),Vector3(.83,0,-12.78),Vector3(2.65,0,-12.78)],"bathroom after generator"):
		return false
	if !require(game._inside_safe(game.player.position) and game.safe_lamp.visible,"bathroom protection or lighting"):
		return false
	print("PASS delivery, collisions, both stairs, all clue containers, document reading, item collection and generator")
	return true

func ghost_cues() -> bool:
	game.behaviour._cue_left = 300.0
	game.light_return_glimpse = 0.0
	game.player.position = Vector3(1.0,.02,-4.95)
	game.camera.look_at(Vector3(-1.59,1.27,-7.91))
	game.spirit.position = Vector3(.82,-3.03,-20.2)
	await wait_frames(1)
	var doorway_anchors: Array[Vector3] = game._glimpse_doorways()
	game._present_ghost_cue(Behaviour.Cue.DOORWAY)
	if !require(is_instance_valid(game.apparition) and game.apparition.position in doorway_anchors
		and game.apparition.position.distance_to(game.player.position) > 3.7,"observation silhouette missed the visible doorway"):
		return false
	game.player.position = Vector3(.63,.02,-7.91)
	await wait_frames(2)
	if !require(!is_instance_valid(game.apparition) and game.spirit.position.y < -2.9,"approached silhouette lingered or teleported the ghost"):
		return false
	game.player.position = Vector3(.05,.02,-7.20)
	game.player.rotation = Vector3.ZERO
	game.camera.rotation = Vector3.ZERO
	await wait_frames(1)
	game._present_ghost_cue(Behaviour.Cue.BEHIND)
	if !require(is_instance_valid(game.apparition) and game.apparition.position.z > game.player.position.z
		and !game.camera.is_position_in_frustum(game.apparition.position+Vector3.UP*1.2),"stalking apparition did not start behind the player"):
		return false
	game.camera.look_at(game.apparition.position+Vector3.UP*1.2)
	if !require(game.camera.is_position_in_frustum(game.apparition.position+Vector3.UP*1.2),"turning around did not expose the apparition"):
		return false
	await wait_frames(83)
	if !require(!is_instance_valid(game.apparition),"stalking apparition did not expire"):
		return false
	game._present_ghost_cue(Behaviour.Cue.FLICKER)
	if !require(game.mood.warp.visible,"torch interference did not activate screen distortion"):
		return false
	var dimmed := false
	for frame in 30:
		await physics_frame
		dimmed = dimmed or game.beam.light_energy < 2.0
	if !require(dimmed and !game.blackout and game.beam.visible and !game.mood.warp.visible and is_equal_approx(game.beam.light_energy,4.2),
		"stalking interference failed to flicker and restore the beam without starting a blackout"):
		return false
	game.camera.rotation = Vector3.ZERO
	game.player.position = Vector3(.30,.02,-5.0)
	game.spirit.position = Vector3(.30,.02,-5.62)
	game.stalk_goal = game.spirit.position
	game.stalk_repath_left = 1.0
	game.behaviour.recovery_left = 6.0
	game.remaining = 4.0
	game._set_blackout(true)
	var starting_hearts: int = game.hearts
	Input.action_press("walk_forward")
	await wait_frames(26)
	Input.action_release("walk_forward")
	if !require(game.blackout and game.player.position.z < game.spirit.position.z-.3
		and game.hearts == starting_hearts and !game.capture_started,
		"the ghost blocked or hurt the player during a quiet blackout"):
		return false
	game._set_blackout(false)
	game.remaining = 300.0
	print("PASS doorway and behind-player glimpses, torch interference, and unobstructed movement outside hunts")
	return true

func stalk_all_floors() -> bool:
	for trial in [
		[Vector3(.25,.02,-4.30),Vector3(-3.30,.02,-7.85)],
		[Vector3(.10,3.07,-5.20),Vector3(3.96,3.07,-9.24)],
		[Vector3(.84,-3.03,-18.55),Vector3(-4.53,-3.03,-20.88)],
	]:
		game.spirit.position = trial[0]
		game.spirit.velocity = Vector3.ZERO
		game.player.position = trial[1]
		game.stalk_repath_left = 0.0
		await wait_frames(30)
		if !require(game.behaviour.state == Behaviour.State.STALKING and !game.capture_started
			and game.stalk_goal.distance_to(game.player.position) > 2.65
			and absf(game.stalk_goal.y-trial[1].y) < .12 and game.spirit.position.distance_to(trial[0]) > .25,
			"indirect stalking failed to follow a waypoint on storey %.2f" % trial[1].y):
			return false
	print("PASS indirect physical stalking on the ground floor, basement and attic")
	return true

func check_wasd(label: String) -> bool:
	var start: Vector3 = game.player.position
	var initial_yaw: float = game.player.rotation.y
	game.player.rotation.y = .33
	for pair in [[KEY_W,Vector3.FORWARD],[KEY_A,Vector3.LEFT],[KEY_S,Vector3.BACK],[KEY_D,Vector3.RIGHT]]:
		game.player.position = start
		game.player.velocity = Vector3.ZERO
		game.stride_velocity = Vector2.ZERO
		var direction: Vector3 = game.player.basis * pair[1]
		key(pair[0],true)
		await wait_frames(8)
		key(pair[0],false)
		var travel: Vector3 = game.player.position-start
		if !require(travel.dot(direction) > .18,"%s did not move in camera-relative direction %s" % [label,pair[1]]):
			return false
	game.player.position = start
	game.player.rotation.y = initial_yaw
	game.player.velocity = Vector3.ZERO
	game.stride_velocity = Vector2.ZERO
	return true

func mask_and_wine() -> bool:
	game.player.position = Vector3(3.2,.02,-12.78)
	game.player.rotation.y = 0.0
	game.spirit.position = Vector3(.3,.02,-5.0)
	game.behaviour.recovery_left = 20.0
	game.remaining = 4.0
	game._set_blackout(true)
	if !require(!game.sight_active,"Mask revealed the ghost without input"):
		return false
	tap(KEY_F)
	if !require(game.sight_active and game.artifacts.mask_seconds_left == 3.0,"F did not start the full Mask reveal"):
		return false
	var initial_z: float = game.player.position.z
	Input.action_press("walk_forward")
	await wait_frames(8)
	if !require(game.player.position.z < initial_z and initial_z-game.player.position.z < .5,"Wine movement did not ease into forward movement"):
		Input.action_release("walk_forward")
		return false
	var start_z: float = game.player.position.z
	await wait_frames(6)
	Input.action_release("walk_forward")
	if !require(absf(start_z-game.player.position.z-.375)<.001,"Wine speed or forward input in blackout"):
		return false
	var time_left: float = game.artifacts.mask_seconds_left
	tap(KEY_F)
	if !require(game.artifacts.mask_seconds_left == time_left,"repeat F restarted the reveal"):
		return false
	await wait_frames(162)
	key(KEY_D,true)
	await wait_frames(3)
	if !require(game.sight_active and game.artifacts.mask_seconds_left <= 1.0/60.0 + .000001,"Mask reveal did not last until the final tick"):
		key(KEY_D,false)
		return false
	var before_expiry: float = game.stride_velocity.x
	await wait_frames(1)
	key(KEY_D,false)
	if !require(game.blackout and !game.sight_active and before_expiry > 0.0 and game.stride_velocity.x >= before_expiry,
		"Mask expiry changed movement direction or lasted longer than three seconds"):
		return false
	if !await check_wasd("blackout with Pallid Mask"):
		return false
	game._set_blackout(false)
	game.remaining = 4.0
	game._set_blackout(true)
	tap(KEY_F)
	if !require(game.sight_active,"Mask could not be used in a later blackout"):
		return false
	game._set_blackout(false)
	tap(KEY_F)
	if !require(!game.sight_active,"Mask revealed the ghost in light"):
		return false
	if !await check_wasd("light return with Pallid Mask"):
		return false

	game.player.position = Vector3(.30,.02,-3.00)
	game.spirit.position = Vector3(.30,.02,-7.00)
	game.remaining = 2.9
	game.behaviour.recovery_left = 0.0
	game._set_blackout(true)
	tap(KEY_F)
	if !require(!game.sight_active,"Mask started with too little blackout time"):
		return false
	start_z = game.spirit.position.z
	await wait_frames(12)
	if !require(absf(game.spirit.position.z-start_z-.51)<.001,"Wine did not raise pursuit speed to 2.55 m/s"):
		return false
	game.remaining = 300.0
	game._set_blackout(false)
	start_z = game.spirit.position.z
	await wait_frames(12)
	if !require(is_equal_approx(start_z,game.spirit.position.z),"light return did not freeze pursuit"):
		return false
	await wait_frames(24)
	start_z = game.spirit.position.z
	await wait_frames(12)
	if !require(absf(start_z-game.spirit.position.z-.164)<.001,"Wine did not raise retreat speed to 0.82 m/s"):
		return false
	print("PASS Mask input, 180-tick reveal, movement through expiry and light return, and Wine movement speeds")
	return true

func painting_haunts() -> bool:
	var before: float = game.behaviour.aggression
	game.behaviour._cue_left = 300.0
	game.player.position = Vector3(.65,.02,-10.63)
	if !require(!game.painting_frame.visible and game.haunts.tick(10.0) == Haunts.Cue.NONE,"carrying the Painting triggered a haunt"):
		return false
	if !await use("mount") or !require(game.painting_frame.visible and game.artifacts.painting_mounted
		and !game.artifacts.painting_carried and game.artifacts.seals_broken == 3 and game.behaviour.aggression > before
		and game.painting_silence > 0.0 and game.mood.warp.visible,
		"Painting mount dropped the painting, counted a seal, or did not escalate"):
		return false
	game._interact("mount")
	if !require(game.artifacts.seals_broken == 3,"reusing the mount counted a seal"):
		return false
	game.player.position = Vector3(0,.02,-5.0)
	game.player.rotation.y = 0.0
	game.spirit.position = Vector3(0,-3.03,-20.0)
	game.spare_count = 0
	game.remaining = .015
	game.behaviour.recovery_left = 8.0
	game._set_blackout(true)
	await wait_frames(1)
	if !require(!game.blackout and absf(game.remaining-4.75)<.02,"Painting did not shorten the next light cycle"):
		return false
	game.remaining = 300.0
	await wait_frames(100)
	game.haunts._cues.assign([Haunts.Cue.APPARITION])
	game.haunts._remaining = .001
	await wait_frames(1)
	if !require(is_instance_valid(game.apparition) and game.spirit.position.y < -2.9,"Painting apparition missing or moved the ghost"):
		return false
	await wait_frames(ceili(game.haunt_visual_left*60)+2)
	if !require(!is_instance_valid(game.apparition),"Painting apparition did not clear"):
		return false
	game.haunts._cues.assign([Haunts.Cue.SCARE])
	game.haunts._scare_left = 0.0
	game.haunts._remaining = .001
	await wait_frames(1)
	if !require(game.haunting_scare and !game.capture_started,"Painting scare missing or triggered real capture"):
		return false
	await wait_frames(19)
	if !require(!game.haunting_scare,"Painting scare did not clear"):
		return false
	var cues := {}
	var last_scare := 0
	for elapsed in range(1,241):
		var cue: Haunts.Cue = game.haunts.tick(1.0)
		cues[cue] = true
		if cue == Haunts.Cue.SCARE:
			if !require(elapsed-last_scare >= Haunts.SCARE_SPACING,"Painting scares fired too close together"):
				return false
			last_scare = elapsed
	if !require(cues.has_all([Haunts.Cue.NOISE,Haunts.Cue.APPARITION,Haunts.Cue.SCARE]),"Painting did not schedule all three haunt cues"):
		return false
	game.haunts._remaining = 300.0
	print("PASS Painting mount, silence and distortion, shorter light cycle, and spaced scares")
	return true

func chase_and_exit() -> bool:
	# Use a room-to-room route with a real blackout and physical ghost motion.
	game.player.position = Vector3(.31,.02,-7.40)
	game.spirit.position = Vector3(.31,.02,-9.06)
	await wait_frames(1)
	var open_gain: float = game._ghost_step_gain(true)
	game.player.position = Vector3(-3.73,0.02,-13.78)
	game.spirit.position = Vector3(.31,.02,-9.06)
	game.spirit.velocity = Vector3.ZERO
	if !require(game._ghost_step_gain(true) < open_gain,"walls did not dampen chase footsteps"):
		return false
	game.remaining = .035
	game.behaviour.recovery_left = 0.0
	var planted_at: Vector3 = game.step_audio.global_position
	var checked_footfall := false
	for step in 125:
		await wait_frames(1)
		if game.blackout and !checked_footfall and game.step_audio.global_position != planted_at:
			planted_at = game.step_audio.global_position
			await wait_frames(3)
			if !require(game.step_audio.global_position.is_equal_approx(planted_at)
					and game.spirit.global_position.distance_to(planted_at - Vector3.UP*.08) > .02,
					"a footfall moved after being planted"):
				return false
			checked_footfall = true
		if game.blackout and game.spirit.position.x < -.65 and game.spirit.position.z < -11.25: break
	if !require(game.blackout and game.spirit.position.x<-.65 and game.spirit.position.z< -11.25 and !game.capture_started,
		"ghost did not use the kitchen doorway during blackout"):
		return false
	if !require(checked_footfall,"ghost did not produce a footfall along the pursuit route"):
		return false
	game.remaining = .015
	await wait_frames(5)
	if !require(!game.blackout and game.spirit.rig.global_basis.z.normalized().dot((game.spirit.position-game.player.position).normalized())>.75,
		"ghost did not stop and turn away at light return"):
		return false
	game.remaining = 300
	print("PASS kitchen pursuit, wall dampening, fixed footfall position, and light return")
	return await keypad_escape(Ending.Outcome.COMPLETED)

func keypad_escape(expected_ending: Ending.Outcome) -> bool:
	if !await move(Vector3(-4.24,0,-13.76),"exit inscription approach") or !await use("exit_inscription"):
		return false
	var inscription := "Three things began the end. The order, the play, and the price. Return each to the place named below."
	var sequence: String = game.containers.sequence_hint()
	var code: String = game.containers.exit_code()
	var wrong := code.left(2) + str((int(code[2])+1)%10)
	if !require(game.inspection.visible and game.inspection.detail.text == inscription+"\n\n"+sequence,
		"the exit is missing the exact inscription or sequence hint"):
		return false
	tap(KEY_E)
	if !require(!game.inspection.visible,"inscription did not close with E"):
		return false
	if !await move(Vector3(-2.88,0,-14.13),"rear keypad approach"):
		return false
	if !await use("keypad"):
		return false
	var before: float = game.behaviour.aggression
	tap(KEY_0+int(code[0]))
	tap(KEY_ENTER)
	if !require(game.keypad_input == code[0] and game.keypad_message == "Enter all three digits" and game.behaviour.aggression == before,
		"incomplete entry was lost or treated as a wrong code"):
		return false
	tap(KEY_ESCAPE)
	if !require(!game.keypad_open and !game.keypad_panel.visible,"Escape did not close the keypad") or !await use("keypad"):
		return false
	game.containers.read_clues.erase("receipt")
	tap(KEY_0+int(code[0]))
	tap(KEY_1)
	tap(KEY_BACKSPACE)
	tap(KEY_0+int(code[1]))
	tap(KEY_0+int(code[2]))
	tap(KEY_8)
	if !require(game.keypad_input == code,"Backspace or the three-digit limit failed"):
		return false
	tap(KEY_ENTER)
	if !require(!game.door_open and game.keypad_message == "Find all three clues first" and game.behaviour.wrong_codes == 0,
		"keypad bypassed the required documents or penalized a correct code"):
		return false
	game.containers.read_clues["receipt"] = true
	for digit in wrong:
		tap(KEY_0+int(digit))
	tap(KEY_ENTER)
	if !require(!game.door_open and game.keypad_open and game.keypad_message == "Code rejected"
		and game.behaviour.wrong_codes == 1 and game.behaviour.aggression > before,"first wrong code did not reject and escalate"):
		return false
	before = game.behaviour.aggression
	for digit in wrong:
		tap(KEY_0+int(digit))
	tap(KEY_ENTER)
	if !require(game.behaviour.wrong_codes == 2 and game.behaviour.aggression > before,"repeated wrong codes did not escalate"):
		return false
	for digit in code:
		tap(KEY_KP_0+int(digit))
	tap(KEY_KP_ENTER)
	await wait_frames(30)
	if !require(game.door_open and game.door_body.collision_layer==0 and !game.escaped and !game.ending.visible,
		"valid round code did not open the exit or triggered the ending at the keypad"):
		return false
	if !await move(Vector3(-2.84,0,-16.59),"step outside the keypad exit"):
		return false
	await wait_frames(42)
	if !require(game.escaped and game.ended and game.ending.visible and game.ending.outcome == expected_ending
		and game.ending.modulate.a > .99 and !game.keypad_open and !game.hint.visible,
		"the outside threshold did not show the expected ending"):
		return false
	print("PASS exit inscriptions, keypad controls, clue gate, wrong-code escalation, and %s with %d seals" %
		[game.ending.heading.text,game.artifacts.seals_broken])
	return true

func replay_without_generator(selected_seals: int, expected_ending: Ending.Outcome) -> bool:
	reload_current_scene()
	await scene_changed
	game = current_scene
	await wait_frames(4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 427
	game.containers.populate(rng)
	if !await main_playthrough(selected_seals):
		return false
	var seal_count: int = game.artifacts.seals_broken
	if !await route([Vector3(2.16,-3.05,-21.66),Vector3(.84,-3.05,-21.66),Vector3(.86,-3.05,-17.02),
		Vector3(.86,0,-11.83),Vector3(.65,0,-10.63)],"unsealed cellar return to painting mount"):
		return false
	if !await use("mount") or !require(game.artifacts.painting_mounted and game.artifacts.seals_broken == seal_count,
		"mounting the Painting counted as a seal"):
		return false
	if !await route([Vector3(.80,0,-11.66),Vector3(.63,0,-12.05),Vector3(-2.55,0,-12.06),
		Vector3(-3.73,0,-13.78)],"route to the exit without the generator"):
		return false
	if !await keypad_escape(expected_ending):
		return false
	tap(KEY_R)
	await scene_changed
	game = current_scene
	await wait_frames(4)
	return require(!game.ending.visible and game.ending.outcome == Ending.Outcome.NONE and game.containers.read_clues.is_empty()
		and game.artifacts.seals_broken == 0 and !game.artifacts.painting_mounted,"restart retained the ending, clues or artifacts")

func stair_pursuit() -> bool:
	for trial in [
		[Vector3(-.70,.03,-11.45),Vector3(.86,3.07,-15.15),1.0],
		[Vector3(.86,.03,-12.89),Vector3(.87,-3.03,-20.11),-1.0],
	]:
		game.spirit.position = trial[0]
		game.spirit.velocity = Vector3.ZERO
		game.player.position = trial[1]
		game.player.velocity = Vector3.ZERO
		game.remaining = .015
		game.behaviour.recovery_left = 0.0
		for step in 150:
			await wait_frames(1)
			if game.blackout and game.spirit.position.y*trial[2] > 1.65: break
		if !require(game.blackout and game.spirit.position.y*trial[2]>1.65 and !game.capture_started,
			"ghost did not navigate the authored staircase"):
			return false
		game.remaining = .015
		await wait_frames(3)
	for trial in [
		[Vector3(-.70,3.07,-16.32),Vector3(-.18,.02,-9.53),1.0],
		[Vector3(.86,-3.03,-16.94),Vector3(.72,.02,-9.27),-1.0],
	]:
		game.spirit.position = trial[0]
		game.spirit.velocity = Vector3.ZERO
		game.player.position = trial[1]
		game.player.velocity = Vector3.ZERO
		game.remaining = .015
		game.behaviour.recovery_left = 0.0
		for step in 155:
			await wait_frames(1)
			if game.blackout and game.spirit.position.y*trial[2] < 1.25: break
		if !require(game.blackout and game.spirit.position.y*trial[2] < 1.25 and !game.capture_started,
			"ghost could not return toward ground level on the authored staircase"):
			return false
		game.remaining = .015
		await wait_frames(3)
	print("PASS physical ghost navigation in both directions on both stair flights")
	return true

func powered_bathroom_pursuit() -> bool:
	var entry := Vector3(.86,.012,-12.78)
	var inside := Vector3(3.28,.012,-12.78)
	game.player.position = entry
	game.spirit.position = Vector3(1.31,.012,-11.20)
	game.remaining = 4.0
	game.behaviour.recovery_left = 0.0
	game._set_blackout(true)
	if !require(!game._inside_safe(entry) and game._inside_safe(inside)
		and !game._inside_safe(inside+Vector3.UP*3.05) and !game._inside_safe(inside-Vector3.UP*3.05),
		"powered protection extends into the hall or another floor"):
		return false
	if !await move(inside,"bathroom ward must let the player enter"):
		return false
	await wait_frames(140)
	var guard_post: Vector3 = game.bathroom_guard_post.position
	if !require(game.blackout and game._inside_safe(game.player.position) and game.safe_lamp.visible
		and game.bathroom_power_sign.visible and game.spirit.position.distance_to(guard_post)<.12 and !game.capture_started,
		"powered bathroom did not divert pursuit safely to the hall"):
		return false
	if !await move(Vector3(1.36,.012,-12.78),"bathroom ward must let the player leave"):
		return false
	await wait_frames(5)
	if !require(game.blackout and !game.capture_started and !game._inside_safe(game.player.position)
		and game.spirit.position.distance_to(guard_post)>.10,"ghost did not resume pursuit outside the powered bathroom"):
		return false
	game._set_blackout(false)
	print("PASS powered bathroom entry, hallway guard post, blackout protection, and pursuit after leaving")
	return true

func blackout_closes_overlays() -> bool:
	game.spirit.position = Vector3(-4.2,-3.03,-20.8)
	for trial in [["bedroom_drawers",Vector3(4.23,.02,-8.08)],["keypad",Vector3(-2.88,.02,-14.13)]]:
		var id: String = trial[0]
		var keypad := id == "keypad"
		game.player.position = trial[1]
		game.remaining = 30.0
		if !await use(id) or !require(game.keypad_open if keypad else game.inspection.visible,"overlay did not open before blackout"):
			return false
		if keypad:
			tap(KEY_4)
		game.remaining = .015
		game.behaviour.recovery_left = 10.0
		await wait_frames(3)
		if !require(game.blackout and !game.keypad_panel.visible and !game.inspection.visible and !game.hint.visible
			and game.clue_status.visible and game.clue_status.text.split("\n",false).size() == 3,
			"blackout left an interaction overlay open or hid the recorded clues"):
			return false
		game.camera.look_at(game.register_points[id])
		tap(KEY_E)
		if !require(!game.keypad_open and !game.inspection.visible,"E reopened an interaction in darkness"):
			return false
		game.remaining = .015
		await wait_frames(3)
		if !await use(id) or !require((game.keypad_open and game.keypad_input.is_empty()) if keypad else game.inspection.visible,
			"the overlay could not be reopened cleanly after light returned"):
			return false
		tap(KEY_ESCAPE)
	print("PASS documents and keypad close during blackout and reopen cleanly afterward")
	return true

func capture_replay(bathroom: bool, powered: bool, check_opening := false) -> bool:
	reload_current_scene()
	await scene_changed
	game = current_scene
	await wait_frames(4)
	if !await deliver():
		return false
	if check_opening:
		if !await verify_opening(false):
			return false
	else:
		game.opening.advance(60.0+game.torch_off_seconds,game.torch_off_seconds)
	if powered:
		game._interact("generator")
	var room := "bathroom" if bathroom else "master bedroom"
	var power := "powered" if powered else "unpowered"
	game.player.position = Vector3(3.12,.02,-12.78 if bathroom else -9.265)
	game.spirit.position = Vector3(.72,.02,-11.55)
	if !require(game._in_bathroom(game.player.position) == bathroom and !game._inside_safe(game.player.position)
		and game.safe_lamp.visible == powered and game.bathroom_power_sign.visible == powered,
		"unexpected protection or feedback in %s (%s)" % [room,power]):
		return false
	game.remaining = 8.0
	game.behaviour.recovery_left = 0.0
	game._set_blackout(true)
	var hit_frames: Array[int] = []
	var last_hearts: int = game.hearts
	for frame in 420:
		if game.hearts != last_hearts:
			if !require(game.hearts == last_hearts-1,"one contact removed multiple hearts"):
				return false
			if game.hearts > 0 and !require(game.mood.hit_strength() > .8 and game.mood.warp.visible
				and game.heart_status.modulate.g < .7,"nonfatal damage did not start the impact feedback"):
				return false
			hit_frames.append(frame)
			last_hearts = game.hearts
		if game.hit_grace_left > .4 and game.hit_grace_left < .6 and !require(is_zero_approx(game.mood.hit_strength())
			and game.heart_status.modulate.is_equal_approx(Color.WHITE),"impact feedback outlasted the pulse"):
			return false
		if game.capture_started:
			break
		await physics_frame
	if !require(hit_frames.size() == 3 and hit_frames[1]-hit_frames[0] >= 74 and hit_frames[2]-hit_frames[1] >= 74,
		"three contact hits were not separated by the grace period"):
		return false
	if !require(game.capture_started and game.scare_view != null and is_zero_approx(game.mood.hit_strength())
		and !game.clue_status.visible and game.spirit.position.distance_to(game.player.position)<.56
		and game.spirit.position.x > 1.75 and game._in_bathroom(game.spirit.position) == bathroom,
		"ghost did not cross the correct doorway and capture in the %s (%s)" % [room,power]):
		return false
	var scare_rig := game.scare_view.find_child("Wretch",true,false) as Node3D
	if !require(is_instance_valid(scare_rig) and scare_rig.scene_file_path == game.spirit.rig.scene_file_path
		and game.spirit.animation_player(scare_rig).current_animation == &"Lunge","capture did not frame the replacement model"):
		return false
	await wait_frames(72)
	if !require(game.ended and game.hint.text == "R   Restart","capture did not end on black with restart"):
		return false
	tap(KEY_R)
	await scene_changed
	game = current_scene
	await wait_frames(4)
	if !require(game.hearts == 3 and !game.clue_status.visible and game.clue_status.text.is_empty()
		and !game.delivered and game.artifacts.seals_broken == 0 and !game.artifacts.painting_carried
		and !game.artifacts.painting_mounted and game.front_leaf.visible and !game.safe_lamp.visible
		and !game.bathroom_power_sign.visible and game.bathroom_ward.collision_layer == 0,"restart retained a previous run"):
		return false
	print("PASS pursuit into the %s (%s), contact capture, close-up, and restart" % [room,power])
	return true

func overhead() -> void:
	game.set_physics_process(false)
	game.set_process_input(false)
	game.hud.hide()
	game.beam.hide()
	game.low_light.hide()
	game.hands.hide()
	game.spirit.hide()
	game.torch_lamp.hide()
	game.safe_lamp.hide()
	game.main_env.background_color = Color("1b2230")
	game.main_env.ambient_light_color = Color("f5ead0")
	game.main_env.ambient_light_energy = .87
	var viewport := SubViewport.new()
	viewport.size = Vector2i(880,880)
	viewport.world_3d = game.get_world_3d()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 50
	viewport.add_child(camera)
	camera.make_current()
	var notes := Node3D.new()
	game.add_child(notes)
	var legends := {
		"Ground": [
			["Kitchen",Vector2(-4.46,-13.75)],["Living room / pizza",Vector2(-4.7,-5.1)],["Bathroom / safe room",Vector2(4.07,-13.39)],
			["Master bedroom",Vector2(4.66,-8.38)],["Stair core",Vector2(.11,-15.3)],["Keypad exit",Vector2(-2.84,-16.28)],
			["Entry",Vector2(-.04,-1.42)],["Porch",Vector2(.12,1.51)],["Torch",Vector2(-.95,-3.20)],
			["Central hall",Vector2(.09,-7.31)],["Painting",Vector2(.92,-10.73)],
		],
		"Basement": [
			["Boiler / utility",Vector2(-4.26,-20.11)],["Storage",Vector2(1.43,-19.58)],["Generator alcove",Vector2(3.84,-24.21)],
			["Fuse-box clue",Vector2(-3.58,-22.76)],["Artifact",Vector2(3.78,-18.45)],["Battery",Vector2(2.93,-17.19)],
			["Stairs up",Vector2(.82,-14.75)],
		],
		"Attic": [
			["Rafters maze",Vector2(-4.54,-9.70)],["Dusty storage",Vector2(.08,-7.68)],["Secret room",Vector2(4.63,-9.26)],
			["Old crate",Vector2(-2.42,-7.42)],["Artifact",Vector2(2.86,-11.36)],["Battery",Vector2(2.67,-7.59)],
			["Torn playbill",Vector2(.25,-4.82)],["Stairs down",Vector2(.11,-15.08)],
		],
	}
	for floor_name in ["Ground","Basement","Attic"]:
		for name in game.floor_roots:
			game.floor_roots[name].visible = name == floor_name
		for child in game.floor_roots[floor_name].get_children():
			if String(child.name).ends_with("Ceiling") or "Header" in String(child.name):
				child.hide()
		for section in game.stair_root.get_children():
			var flight := String(section.name)
			section.visible = floor_name == "Ground" or (floor_name == "Attic" and flight == "UpFlightTreads") or (floor_name == "Basement" and (flight == "DownFlightTreads" or flight.ends_with("Lower") or flight == "ShaftLowerClosedEnd"))
		var focus: Vector3 = {"Ground":Vector3(-.12,0,-7.6),"Basement":Vector3(-.24,-3.05,-18.61),"Attic":Vector3(-.22,3.05,-10.44)}[floor_name]
		for old in notes.get_children():
			old.free()
		for item in legends[floor_name]:
			var tag := Label3D.new()
			tag.text = item[0]
			tag.rotation.x = -PI/2
			tag.position = Vector3(item[1].x,focus.y+3.41,item[1].y)
			tag.pixel_size = .0105
			tag.font_size = 36
			tag.outline_size = 7
			tag.modulate = Color("fff0c6")
			notes.add_child(tag)
		camera.position = focus+Vector3.UP*22
		camera.look_at(focus,Vector3.FORWARD)
		camera.size = {"Ground":21.0,"Basement":15.3,"Attic":15.4}[floor_name]
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var path := ProjectSettings.globalize_path("res://../Screenshots/Delivery-"+floor_name+"-Overhead.png")
		viewport.get_texture().get_image().save_png(path)
		print("CAPTURE ",path)

func run() -> void:
	rendered = DisplayServer.get_name() != "headless"
	seed(427)
	var scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
	var launch_error := change_scene_to_file(scene_path)
	if launch_error != OK:
		printerr("FAIL startup scene ",scene_path," could not load: ",error_string(launch_error))
		quit(1)
		return
	await scene_changed
	game = current_scene
	await wait_frames(4)
	if !require(game.spirit.rig.scene_file_path == "res://assets/ghost/model/Wretch.tscn"
		and game.spirit.rig.get_node("Pose/Model").scene_file_path.ends_with("wretch_textured.glb")
		and game.spirit.player.has_animation(&"Walk") and game.spirit.player.has_animation(&"Chase"),
		"main scene did not load the lit replacement model and motion clips"):
		return
	if !check_dependencies(scene_path) or !check_loot_seeds() or !check_seal_matrix() or !check_horror_progression() or !require(hall_wall_closed(),"central hallway wall has an opening"):
		return
	game._set_blackout(true)
	if !await check_wasd("blackout without Pallid Mask"):
		return
	print("PASS camera-relative WASD in blackout before unsealing the Mask")
	reload_current_scene()
	await scene_changed
	game = current_scene
	await wait_frames(4)
	if !await main_playthrough() or !await ghost_cues() or !await stalk_all_floors() or !await mask_and_wine() or !await painting_haunts():
		return
	if !await stair_pursuit() or !await powered_bathroom_pursuit() or !await blackout_closes_overlays() or !await chase_and_exit():
		return
	if !await replay_without_generator(0,Ending.Outcome.CANCELLED):
		return
	if !await replay_without_generator(MASK_SEAL,Ending.Outcome.CANCELLED):
		return
	if !await replay_without_generator(MASK_SEAL | WINE_SEAL,Ending.Outcome.COMPLETED):
		return
	if !await capture_replay(true,false,true) or !await capture_replay(false,false) or !await capture_replay(false,true):
		return
	if rendered:
		await overhead()
	quit()
