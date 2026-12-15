extends SceneTree

const Opening = preload("res://layout/DeliveryOpening.gd")
const Seals = preload("res://layout/ArtifactRun.gd").Seal
const Ending = preload("res://layout/DeliveryEnding.gd")
const Manager = preload("res://interaction/ContainerManager.gd")

var game: Node3D

func _initialize() -> void:
	call_deferred("run")

func require(condition: bool, message: String) -> bool:
	if !condition:
		printerr("FAIL ",message," player=",game.player.position," ghost=",game.spirit.position)
		quit(1)
	return condition

func frames(count: int) -> void:
	for frame in count:
		await physics_frame

func tap(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func restart() -> void:
	tap(KEY_R)
	await scene_changed
	game = current_scene
	await frames(4)

func walk(goal: Vector3) -> bool:
	for frame in 300:
		var at: Vector3 = game.player.position
		if game.escaped or (Vector2(at.x-goal.x,at.z-goal.z).length() < .11 and absf(at.y-goal.y) < .23):
			Input.action_release("walk_forward")
			return true
		if game.capture_started:
			break
		if Vector2(at.x-goal.x,at.z-goal.z).length() > .025:
			game.player.look_at(Vector3(goal.x,at.y,goal.z))
		Input.action_press("walk_forward")
		await physics_frame
	Input.action_release("walk_forward")
	for index in game.player.get_slide_collision_count():
		print("Blocked by ",game.player.get_slide_collision(index).get_collider().get_path())
	return require(false,"could not walk to %s" % goal)

func route(points: Array) -> bool:
	for point in points:
		var goal: Vector3 = game.nav.get_point_position(point) if point is int else point
		if !await walk(goal):
			return false
	return true

func use(id: String, action := KEY_E) -> bool:
	game.camera.look_at(game.register_points[id])
	await physics_frame
	var aimed: String = game._interaction_target()
	if !require(aimed == id,"aim %s returned %s" % [id,aimed]):
		return false
	tap(action)
	game.camera.rotation = Vector3.ZERO
	return true

func place_player(at: Vector3) -> void:
	game.player.position = at
	game.player.velocity = Vector3.ZERO
	game.stride_velocity = Vector2.ZERO
	game.player.rotation = Vector3.ZERO
	game.camera.rotation = Vector3.ZERO

func follow_hunt(from: Vector3, to: Vector3, target_height: float) -> bool:
	game.spirit.position = from
	game.spirit.velocity = Vector3.ZERO
	place_player(to)
	await frames(5)
	game.behaviour.recovery_left = 0.0
	game.remaining = 14.0
	game._set_blackout(true)
	for frame in 550:
		await physics_frame
		if game.behaviour.is_hunting() and absf(game.spirit.position.y-target_height) < .18 and game.spirit.position.distance_to(to) < 1.5:
			game._set_blackout(false)
			game.remaining = 300.0
			return true
	print("Pursuit path ",game._reachable(game.spirit.position)," → ",game._reachable(to),
		"; requested next point ",game._route_target(to))
	for index in game.spirit.get_slide_collision_count():
		print("Ghost blocked by ",game.spirit.get_slide_collision(index).get_collider().get_path())
	return require(false,"hunt did not reach %s from %s" % [to,from])

func opening_route() -> bool:
	var entrance: Node3D = game.hinges["front_door"]
	for hinge in game.hinges.values():
		if !require(!hinge.opened,"a house door starts open"):
			return false
	game._interact("front_door")
	if !require(!entrance.opened,"front door opened before reading the porch note"):
		return false
	if !require(!entrance.opened and entrance.body.collision_layer == 1,"front door starts open"):
		return false
	if !await route([0,Vector3(-.16,0,.78)]) or !await use("delivery_note"):
		return false
	if !require(game.inspection.visible and game.inspection.detail.text.contains("table beside the hallway couch"),
			"porch note did not give the delivery instructions"):
		return false
	tap(KEY_ESCAPE)
	if !await route([Vector3(-.56,0,.89)]) or !await use("front_door"):
		return false
	await frames(28)
	if !require(entrance.opened,"front door could not open from the porch"):
		return false
	if !await route([1,2,Vector3(-.12,0,-2.53)]) or !await use("pizza_table"):
		return false
	if !require(!game.tv_audio.playing and game.tv_screen_material.get_shader_parameter("powered") == false,
			"delivery did not cut power to the TV"):
		return false
	if !require(game.pizza.visible and !game.front_leaf.visible and game.infill.visible
			and game.infill_body.collision_layer == 1 and game.opening.elapsed == 0.0,"delivery did not seal and darken the house"):
		return false
	for lamp in game.house_lights:
		if !require(lamp.visible == (lamp == game.hall_lamp),"lighting did not isolate the dim hall fixture"):
			return false
	if !require(game.hall_lamp.light_energy < game.hall_full_energy*.4,"hall fixture did not dim"):
		return false
	if !require(game.torch_glow.is_visible_in_tree() and game.torch_prop.get_parent().get_parent().name == "Hall",
			"hallway torch was missing or dark"):
		return false
	if !await route([3,66,4]) or !await use("torch"):
		return false
	if !require(game.has_torch and game.beam.visible and !game.torch_glow.is_visible_in_tree(),
			"hallway torch could not be picked up"):
		return false
	if !await route([5,6,7]) or !await use("store_door"):
		return false
	await frames(28)
	if !await route([25,26,Vector3(.63,0,-12.0)]):
		return false
	place_player(Vector3(1,.02,-4.95))
	game.camera.look_at(Vector3(-1.59,1.27,-7.91))
	var failures: Array[float] = []
	game.opening.failure_started.connect(func(): failures.append(game.opening.elapsed))
	while game.opening.phase == Opening.Phase.COUNTDOWN:
		await physics_frame
	if !require(game.blackout and !game.beam.visible and failures.size() == 1 and absf(failures[0]-60.0)<.017,
			"first blackout missed the 60-second mark"):
		return false
	if !await hold_peek_window(1) or !require(game.beam.visible and failures.size() == 1,
			"first encounter did not restore the torch exactly once"):
		return false
	game.remaining = .016
	await frames(2)
	if !await hold_peek_window(2):
		return false
	game.remaining = 300.0
	print("PASS porch note gate, TV power cut, hallway torch, exact 60-second failure, and two nonlethal peeks")
	return true

func hold_peek_window(number: int) -> bool:
	var origin: Vector3 = game.spirit.position
	var visible := false
	while game.blackout:
		if !require(game.cycle == number and !game.behaviour.is_hunting() and game.hearts == 3
				and game.spirit.position.is_equal_approx(origin)
				and (game.player.collision_mask & game.GHOST_LAYER) == 0,"intro blackout began pursuit or hurt the player"):
			return false
		visible = visible or (is_instance_valid(game.apparition) and game.apparition.visible)
		await physics_frame
	return require(visible and !is_instance_valid(game.apparition),"intro blackout missed a visible doorway peek or left it behind")


func open_ground_room_doors() -> bool:
	for id in ["bedroom_door","bathroom_door"]:
		var stand := reachable_stand(id)
		if !require(stand.is_finite(),"cannot reach "+id):
			return false
		place_player(stand)
		await frames(2)
		if !await use(id):
			return false
		await frames(28)
		if !require(game.hinges[id].opened,"door sweeps into its approach "+id):
			return false
	place_player(Vector3(.29,.02,-2.04))
	await frames(3)
	return true


func circulation() -> bool:
	if !await route([3,66,4,8,9,10,11,12,13,18,19,18,13,12,11,67,20,6,5,14,21,14,5,6,7,15,16,17,16,15,7]):
		return false
	# Walk the loop in both directions through the two distinct entries.
	if !await route([6,27,28,29,30,31,32,78,79,33,34,35,36,35,37,38,76,77,40,85,74,85,40,
			84,39,79,41,42,43,42,44,42,41,79,39,84,40,77,76,38,37,35,34,33,79,78,32,31,30,29,28,27,6]):
		return false
	if !await route([5,4,66,3,2,64,45,46,47,48,49,50,51,52,53,54,55,54,53,59,60,61,
			60,63,60,59,53,62,71,72,71,70,69,68,52,51,50,49,48,47,46,45,64,2]):
		return false
	print("PASS complete ground-floor loop, bedroom, bathroom, and both stair flights in both directions")
	return true

func find_item(item: String) -> String:
	for id in game.containers.slots:
		if game.containers.slots[id].item == item:
			return id
	return ""

func reachable_stand(id: String) -> Vector3:
	var aim: Vector3 = game.register_points[id]
	var at: Vector3 = game.player.position
	for radius in [1.22,1.64,1.93]:
		for angle in range(0,360,22):
			var sample := Vector3(aim.x,at.y,aim.z) + Vector3(radius,0,0).rotated(Vector3.UP,deg_to_rad(angle))
			var floor_ray := PhysicsRayQueryParameters3D.create(sample+Vector3.UP*.24,sample-Vector3.UP*.35,1)
			var space := game.get_world_3d().direct_space_state
			if space.intersect_ray(floor_ray).is_empty():
				continue
			var eye := sample+Vector3.UP*1.55
			var query := PhysicsRayQueryParameters3D.create(eye,eye+eye.direction_to(aim)*2.50,3,[game.player.get_rid()])
			query.collide_with_areas = true
			var result := space.intersect_ray(query)
			if result.is_empty() or result.collider.get_meta("interaction_key","") != id:
				continue
			for point in game.nav.get_point_ids():
				var waypoint: Vector3 = game.nav.get_point_position(point)
				if absf(waypoint.y-at.y) < .04 and waypoint.distance_to(sample) < 3.2 and game._route_clear(waypoint,sample):
					return sample
	return Vector3.INF

func container_stand(id: String) -> Vector3:
	# Aim at furniture before opening it, or aim directly at its visible contents.
	if game._has_container_door(id) and !game.open_slots.has(id):
		return reachable_stand(id)
	return reachable_stand("loot:"+id)


func check_loot_access() -> bool:
	var floors := {
		Manager.Room.BASEMENT_UTILITY: 55, Manager.Room.BASEMENT_STORAGE: 53,
		Manager.Room.DUSTY_STORAGE: 32, Manager.Room.ATTIC: 32,
		Manager.Room.MASTER_BEDROOM: 21, Manager.Room.KITCHEN: 18, Manager.Room.OTHER: 16,
	}
	for id in game.containers.slots:
		if !game.found_props.has(id) and !game._has_container_door(id):
			continue
		place_player(game.nav.get_point_position(floors[game.containers.slots[id].room]))
		await frames(2)
		if game._has_container_door(id):
			if !require(reachable_stand(id).is_finite(),"no clear approach to container "+id):
				return false
			game._interact(id)
			await frames(18)
		if game.found_props.has(id) and !game.containers.slots[id].resolved:
			if !require(reachable_stand("loot:"+id).is_finite(),"no clear approach to contents of "+id):
				return false
		if game.open_slots.has(id):
			game._interact(id)
			await frames(18)
	print("PASS a clear aim position for every door and item in the randomized containers")
	return true

func take_world_item(id: String) -> bool:
	var stand := container_stand(id)
	if !require(stand.is_finite(),"no reachable opening or pick-up position for "+id):
		return false
	place_player(stand)
	await frames(3)
	if !game._has_container_door(id) or game.open_slots.has(id):
		return await use("loot:"+id)
	if !await use(id):
		return false
	await frames(18)
	if !require(!game.inspection.visible and game.open_slots.has(id),"opening "+id+" showed a modal or failed"):
		return false
	stand = reachable_stand("loot:"+id)
	if !require(stand.is_finite(),"no reachable contents for "+id):
		return false
	place_player(stand)
	await frames(3)
	return await use("loot:"+id)


func get_carryable(item: String, near_point: int) -> bool:
	var id := find_item(item)
	if !require(!id.is_empty(),"missing "+item):
		return false
	place_player(game.nav.get_point_position(near_point))
	await frames(3)
	if !await take_world_item(id):
		return false
	return require(game.held_item == item,"did not equip "+item)


func door_and_cellar() -> bool:
	var cellar: Node3D = game.hinges["basement_door"]
	var stand := Vector3(.29,.02,-2.04)
	place_player(stand)
	await frames(3)
	if !await use("basement_door"):
		return false
	if !require(!game.basement_unlocked and !cellar.opened and cellar.body.collision_layer == 1,
			"cellar is not physically locked at the start"):
		return false
	var id := find_item("basement_key")
	var cupboard_floors := {"hall_cupboard":6,"kitchen_cupboard":18,"attic_cupboard":40}
	if !require(cupboard_floors.has(id),"cellar key spawned outside a cupboard"):
		return false
	if !await get_carryable("basement_key",cupboard_floors[id]):
		return false
	place_player(stand)
	await frames(3)
	if !await use("basement_door",KEY_Q):
		return false
	await frames(27)
	if !require(game.basement_unlocked and cellar.opened and game.held_item.is_empty(),
			"cellar key did not open the door and leave the hand"):
		return false
	if !await use("basement_door"):
		return false
	await frames(27)
	if !require(!cellar.opened,"cellar door could not be closed after unlocking"):
		return false
	if !await use("basement_door"):
		return false
	await frames(27)
	print("PASS cellar starts locked, key comes from a cupboard, and the door can close and reopen")
	return require(cellar.opened,"unlocked cellar door did not reopen")


func read_clue(item: String) -> bool:
	var id := find_item(item)
	if !require(!id.is_empty(),"missing clue "+item):
		return false
	if !await take_world_item(id):
		return false
	if !require(game.inspection.visible and game.containers.read_clues.has(item)
			and game.inspection.mark.visible,"document did not update cutout "+id):
		return false
	tap(KEY_ESCAPE)
	return require(!game.found_props[id].visible,"read hint still offered an interaction")

func test_pursuit() -> bool:
	if !await follow_hunt(Vector3(-.91,.02,-8.88),Vector3(.731,3.07,-8.52),3.05):
		return false
	if !await follow_hunt(Vector3(.731,3.07,-8.52),Vector3(-.91,.02,-8.72),0.0):
		return false
	if !await follow_hunt(Vector3(.73,.02,-2.00),Vector3(.29,-3.03,-4.82),-3.05):
		return false
	if !await follow_hunt(Vector3(.29,-3.03,-4.82),Vector3(.14,.02,-2.05),0.0):
		return false
	print("PASS ghost pursuit up and down the attic flight and basement switchback")
	return true

func painting_and_attic_supplies() -> bool:
	if !await get_carryable("painting",53):
		return false
	if !require(!game.cellar_painting_art.is_visible_in_tree(),"painting stayed visible in the cellar after pickup"):
		return false
	var attic_cell := ""
	for key in Manager.BATTERY_SLOTS[2]:
		if game.containers.slots[key].item == "battery":
			attic_cell = key
	for key in ["painting_clue",attic_cell]:
		place_player(game.nav.get_point_position(32))
		await frames(2)
		if !await take_world_item(key):
			return false
		if !require(game.containers.slots[key].resolved,"interaction did not resolve "+key):
			return false
		if key == "painting_clue":
			if !require(game.inspection.detail.text.contains("central hall"),"painting clue did not name the hall"):
				return false
			tap(KEY_ESCAPE)
	var props: Node3D = game.floor_props.Attic
	if !require(!props.get_node("SpareCell").visible and game.held_item == "battery"
			and game.item_slots[0] == "painting" and game.item_slots[1] == "battery"
			and game.dropped_items.is_empty(),"picking up a second item did not store both items"):
		return false
	tap(KEY_1)
	if !require(game.held_item == "painting" and game.artifacts.painting_carried,"slot 1 did not equip the painting"):
		return false
	place_player(Vector3(.52,.02,-5.84))
	await frames(3)
	var before: int = game.artifacts.seals_broken
	if !await use("mount",KEY_Q):
		return false
	if !require(game.mounted_art.is_visible_in_tree() and game.held_item.is_empty()
			and game.item_slots[1] == "battery" and game.artifacts.seals_broken == before,"hanging the painting did not work or changed the seal count"):
		return false
	print("PASS cellar painting, observatory clue, two-slot selection, and the hall mount")
	return true

func visit_generator() -> bool:
	place_player(Vector3(1.02,-2.86,-19.73))
	await frames(2)
	var stand := reachable_stand("generator")
	if !require(stand.is_finite(),"generator interaction is obstructed"):
		return false
	place_player(stand)
	await frames(2)
	return await use("generator",KEY_Q)


func tune_television() -> bool:
	var note := find_item("tv_note")
	if !require(!note.is_empty() and game._has_container_door(note),"TV note is outside the openable furniture"):
		return false
	var room: int = game.containers.slots[note].room
	var level_start := 53 if room in Manager.BASEMENT_ROOMS else (32 if room in Manager.ATTIC_ROOMS else 16)
	place_player(game.nav.get_point_position(level_start))
	await frames(2)
	if !await take_world_item(note):
		return false
	if !require(game.inspection.visible and game.inspection.detail.text ==
			"Seconds in a minute, ticking away—switch to the frequency where the yellow robes sway.",
			"wrong text or missing TV note"):
		return false
	tap(KEY_ESCAPE)
	place_player(Vector3(-4.72,.02,-4.25))
	await frames(2)
	var stand := reachable_stand("television")
	if !require(stand.is_finite(),"TV is not reachable"):
		return false
	place_player(stand)
	await frames(2)
	if !await use("television"):
		return false
	tap(KEY_2)
	tap(KEY_6)
	tap(KEY_ENTER)
	if !require(game.tv_tuning and game.keypad_message == "No signal" and !game.containers.tv_digit_seen,
			"the wrong channel revealed a digit"):
		return false
	tap(KEY_6)
	tap(KEY_0)
	tap(KEY_ENTER)
	return require(!game.tv_tuning and game.tv_digit_label.visible and (game.tv_audio.playing or DisplayServer.get_name() == "headless")
			and game.tv_digit_label.text.ends_with(game.containers.exit_code().left(1)),
			"channel 60 did not display the first digit")


func documents_and_escape() -> bool:
	for trial in [["ticket",51],["playbill",32],["receipt",21]]:
		place_player(game.nav.get_point_position(trial[1]))
		await frames(2)
		if !await read_clue(trial[0]):
			return false
	if !require(game.clue_status.text.split("\n").size() == 2 and !game.containers.has_all_clues(),"TV digit appeared without tuning"):
		return false
	if !await tune_television():
		return false
	if !require(game.clue_status.text.split("\n").size() == 3 and game.containers.has_all_clues(),"corner lost clues"):
		return false

	if !await visit_generator():
		return false
	if !require(game.fuses_installed == 0 and !game.safe_lamp.visible,"the generator started without fuses"):
		return false
	if !await get_carryable("fuse_a",16) or !await visit_generator():
		return false
	if !require(game.fuses_installed == 1 and !game.safe_lamp.visible and game.held_item.is_empty(),
			"the generator started too early or the first socket was not retained"):
		return false
	if !await visit_generator():
		return false
	if !require(game.fuses_installed == 1 and !game.safe_lamp.visible,"one fuse could be installed twice"):
		return false
	if !await get_carryable("fuse_b",40) or !await visit_generator():
		return false
	if !require(game.fuses_installed == 2 and !game.artifacts.is_unsealed(Seals.GENERATOR) and !game.safe_lamp.visible,
			"the second fuse broke the seal automatically"):
		return false
	if !await visit_generator() or !require(game.artifacts.is_unsealed(Seals.GENERATOR)
			and game.artifacts.seals_broken == 1 and !game.safe_lamp.visible and game.seal_warning.visible,
			"generator seal did not warn or powered the bathroom too early"):
		return false
	if !await visit_generator():
		return false
	if !require(game.artifacts.is_unsealed(Seals.GENERATOR) and game.safe_lamp.visible
			and game._inside_safe(Vector3(3.13,0,-11.52)) and !game._inside_safe(Vector3(3.25,0,-7.8)),
			"generator did not protect only the bathroom"):
		return false
	place_player(Vector3(3.18,.02,-11.15))
	game.spirit.position = Vector3(.64,.02,-9.7)
	var prior_hearts: int = game.hearts
	game.behaviour.recovery_left = 0.0
	game.remaining = 4.0
	game._set_blackout(true)
	await frames(135)
	if !require(game.blackout and game.hearts == prior_hearts and !game._in_bathroom(game.spirit.position)
			and game.spirit.position.distance_to(game.bathroom_guard_post.position) < .72,"protected bathroom was breached"):
		return false
	game._set_blackout(false)
	game.remaining = 300.0

	place_player(Vector3(-3.31,.02,-12.12))
	await frames(2)
	if !await use("exit_inscription"):
		return false
	if !require(game.inspection.visible and game.inspection.detail.text.contains(game.containers.sequence_hint()),
			"exit inscription did not show the run's clue order"):
		return false
	tap(KEY_ESCAPE)
	if !await use("keypad"):
		return false
	var code: String = game.containers.exit_code()
	for digit in ("%03d" % posmod(int(code)+1,1000)):
		tap(KEY_0+int(digit))
	tap(KEY_ENTER)
	if !require(!game.door_open and game.behaviour.wrong_codes == 1,"wrong keypad code unlocked the exit"):
		return false
	for digit in code:
		tap(KEY_0+int(digit))
	tap(KEY_ENTER)
	await frames(28)
	if !require(game.door_open and game.exit_unlocked and game.hinges["exit"].opened,"correct keyed code did not open the exit"):
		return false
	if !await route([19,Vector3(-3.38,0,-14.69)]):
		return false
	if !require(game.escaped and game.ending.outcome == Ending.Outcome.CANCELLED,"physical exit did not submit the ending"):
		return false
	print("PASS physical clue interactions, powered bathroom ward, wrong and correct keypad codes, and walk-out ending")
	return true

func verify_capture() -> bool:
	await restart()
	if !require(game.hearts == 3 and !game.clue_status.visible and !game.infill.visible,"escape restart kept previous run state"):
		return false
	game._interact("pizza_table")
	game._interact("torch")
	game.opening.advance(Opening.FAILURE_AT+game.torch_off_seconds,game.torch_off_seconds)
	game.behaviour.advance(60.0,false)
	game.cycle = 2
	for remaining_hearts in [2,1,0]:
		place_player(Vector3(3.19,.02,-7.85))
		game.spirit.position = Vector3(2.39,.02,-7.85)
		game.spirit.velocity = Vector3.ZERO
		game.hit_grace_left = 0.0
		game.behaviour.recovery_left = 0.0
		game.remaining = 12.0
		game._set_blackout(true)
		for frame in 160:
			await physics_frame
			if game.hearts == remaining_hearts:
				break
		if !require(game.hearts == remaining_hearts and game.audio_cues._caught.playing and game.audio_cues._caught.stream == game.audio_cues.capture_scream,
				"contact did not consume exactly one heart and select the caught sound"):
			return false
		if remaining_hearts == 0:
			await frames(240)
			if !require(game.capture_started and game.ended,"third hit did not lead to death and respawn"):
				return false
			break
		if !require(!game.blackout and game.beam.visible and !game.capture_started
				and game.mood.hit_strength() > .4,"a survivable hit did not end darkness and restore the torch"):
			return false
		if remaining_hearts == 2:
			var flicker := false
			for frame in 42:
				await physics_frame
				flicker = flicker or game.torch_damage_dip > 0.0
			if !require(flicker and game.hearts == 2,"the damaged torch did not flicker or nearby contact removed another heart"):
				return false
		elif !require(game.mood.vision_injury > 0.0,"the second hit did not darken and blur vision"):
			return false
	await restart()
	if !require(game.hearts == 3 and !game.blackout and !game.capture_started and !game.ending.visible,"capture restart did not reset the run"):
		return false
	print("PASS bedroom capture, directional hit feedback, and clean restart after capture and escape")
	return true

func cupboard_and_tv() -> bool:
	for gate in game.delivery_gates:
		var x: float = gate.position.x
		var z: float = gate.position.z
		var path := PhysicsRayQueryParameters3D.create(Vector3(x,1.25,z+.4),Vector3(x,1.25,z-.4),1)
		var hit := game.get_world_3d().direct_space_state.intersect_ray(path)
		if !require(!hit.is_empty() and hit.collider.has_meta("delivery_gate"),"exploration route was open before delivery"):
			return false
	game._interact("hall_cupboard")
	game._interact("loot:"+find_item("basement_key"))
	if !require(game.open_slots.is_empty() and game.held_item.is_empty(),"loot could be acquired before pizza placement"):
		return false
	# Traverse the hall between the bedroom and bathroom with the cupboard fully open.
	var space := game.get_world_3d().direct_space_state
	for x in [1.85,2.20,2.41]:
		var start := Vector3(x,1.69,-9.30)
		var end := Vector3(x,1.69,-8.74)
		var ray := PhysicsRayQueryParameters3D.create(start,end,1)
		var hit := space.intersect_ray(ray)
		if !require(!hit.is_empty() and "HallCupboardReturn" in String(hit.collider.get_path()),
				"cupboard side can be seen or walked through"):
			return false
	var tv: AudioStreamPlayer3D = game.tv_audio
	if !require(tv.stream is AudioStreamOggVorbis and tv.stream.loop and tv.stream.get_length() > 12.0
			and tv.max_distance < 7.0 and tv.get_parent().name == "Television",
			"TV is missing local looping static"):
		return false
	var store: Node3D = game.hinges["store_door"]
	var shape := store.body.get_node("Solid") as CollisionShape3D
	if !require(absf(shape.global_position.y + shape.shape.size.y*.5 - 2.20) < .035,
			"store door no longer reaches the lintel"):
		return false
	print("PASS recessed cupboard, open cabinet clearance, store door height and localized TV static resource")
	return true


func animate_hall_cupboard() -> bool:
	var motion: Node = game.moving_containers["hall_cupboard"]
	place_player(Vector3(.54,.02,-9.30))
	await frames(3)
	if !await use("hall_cupboard"):
		return false
	await frames(20)
	if !require(!game.inspection.visible and game.open_slots.has("hall_cupboard"),"cupboard opened a text panel"):
		return false
	for part in motion.parts.keys():
		var door := part as MeshInstance3D
		var bounds := door.get_aabb()
		for point in 8:
			var world := door.to_global(bounds.get_endpoint(point))
			if !require(world.x > 1.75 and world.z > -9.65 and world.z < -8.99,
					"open cupboard hinges cross surrounding trim"):
				return false
	game._interact("hall_cupboard")
	await frames(18)
	if !require(!game.open_slots.has("hall_cupboard"),"cupboard could not close"):
		return false
	return true


func check_plans() -> bool:
	var space := game.get_world_3d().direct_space_state
	for segment in [
		[Vector3(-5.85,4.45,-4.86),Vector3(-7.10,4.45,-4.86)],
		[Vector3(5.90,4.45,-4.86),Vector3(7.10,4.45,-4.86)],
		[Vector3(0,4.45,1.54),Vector3(0,4.45,2.58)],
		[Vector3(0,4.45,-13.0),Vector3(0,4.45,-14.05)],
		[Vector3(-4.80,4.50,-1.55),Vector3(-3.72,4.50,-1.55)],
		[Vector3(-3.80,4.50,-.30),Vector3(-3.80,4.50,-1.55)],
		[Vector3(-4.80,4.50,-.30),Vector3(-4.80,4.50,.79)],
		[Vector3(-.917,3.56,-8.78),Vector3(-.917,3.56,-9.72)],
		[Vector3(.73,2.86,-13.0),Vector3(.73,2.86,-14.05)],
	]:
		var ray := PhysicsRayQueryParameters3D.create(segment[0],segment[1],1)
		if !require(!space.intersect_ray(ray).is_empty(),"open attic boundary at %s" % segment[0]):
			return false
	for id in game.nav.get_point_ids():
		var a: Vector3 = game.nav.get_point_position(id)
		for neighbor in game.nav.get_point_connections(id):
			var b: Vector3 = game.nav.get_point_position(neighbor)
			if id < neighbor and absf(a.y-b.y) < .05 and !(id == 0 and neighbor == 1):
				if !require(game._route_clear(a,b),"blocked link %d to %d" % [id,neighbor]):
					return false
	var rng := RandomNumberGenerator.new()
	var manager := Manager.new()
	manager.slots = game.containers.slots.duplicate(true)
	var observed := {}
	var tv_cupboards := {}
	var key_cupboards := {}
	for trial in 256:
		rng.seed = trial
		manager.populate(rng,game._marked_loot(rng))
		manager.place_tv_note(rng,game.moving_containers.keys().filter(game._has_container_door))
		manager.roll_code(rng)
		var counts := {}
		for slot in manager.slots.values():
			counts[slot.item] = counts.get(slot.item,0)+1
		for key in manager.slots:
			if manager.slots[key].item == "tv_note":
				tv_cupboards[key] = true
		for item in ["tv_note","mask","wine","painting","ticket","playbill","receipt","basement_key","fuse_a","fuse_b"]:
			if !require(counts.get(item,0)==1,"invalid count for "+item):
				return false
		for choices in Manager.BATTERY_SLOTS:
			if !require(choices.filter(func(key): return manager.slots[key].item == "battery").size() == 1,"expected one battery per floor"):
				return false
		var slots := manager.slots
		for id in ["hall_cupboard","kitchen_cupboard","attic_cupboard"]:
			if slots[id].item == "basement_key":
				key_cupboards[id] = true
		observed[slots.observatory_trunk.item == "wine"] = true
		var playbill_location := slots.keys().filter(func(key): return slots[key].item == "playbill")
		if !require(slots.artifact_cellar.item == "mask" and playbill_location.size() == 1
				and slots[playbill_location[0]].room == Manager.Room.DUSTY_STORAGE
				and slots.artifact_case.item == "painting" and slots.painting_clue.item == "painting_note"
				and counts.get("battery",0)==3,"marked item displaced in seed %d" % trial):
			return false
	if !require(observed.has_all([true,false]) and key_cupboards.size() == 3 and tv_cupboards.size() >= 3,"marked loot did not vary across valid placements"):
		return false
	print("PASS attic windows and guards, same-floor navigation links, and 256 marked loot rolls")
	return true

func run() -> void:
	var result := change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	if result != OK:
		quit(1)
		return
	await scene_changed
	game = current_scene
	await frames(4)
	if !await cupboard_and_tv():
		return
	place_player(game.floor_roots.Ground.get_node("PlayerStart").position)
	await frames(3)
	if !await opening_route() or !await door_and_cellar() or !await open_ground_room_doors() or !check_plans() or !await circulation() or !await check_loot_access() or !await animate_hall_cupboard():
		return
	if !await test_pursuit() or !await painting_and_attic_supplies() or !await documents_and_escape() or !await verify_capture():
		return
	quit()
