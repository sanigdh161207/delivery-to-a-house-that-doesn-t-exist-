extends SceneTree

var game
var rendered := false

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
		var inverted: bool = game.blackout and game.mask_unsealed
		Input.action_release("walk_forward" if inverted else "walk_back")
		Input.action_press("walk_back" if inverted else "walk_forward")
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

func main_playthrough() -> bool:
	if !await move(Vector3(0,0,-1.88),"porch to couch") or !await use("couch"):
		return false
	if !require(game.delivered and game.infill.visible and !game.front_leaf.visible and game.pizza.visible,
		"delivery state or disappearing door"):
		return false
	if !require(!clear_ray(Vector3(0,1.55,-.8),Vector3(0,1.55,1.4)),"front wall collision"):
		return false
	if !await move(Vector3(-.43,0,-3.12),"yellow torch") or !await use("torch"):
		return false
	if !require(game.has_torch and game.beam.visible,"torch pickup"):
		return false
	# Geometry verification uses time to walk and inspect each branch. The
	# pursuit test below runs real darkness and real CharacterBody3D movement.
	game.remaining = 300
	if !await route([Vector3(0,0,-7.92),Vector3(-2.53,0,-7.92),Vector3(-3.12,0,-7.92),
		Vector3(-3.12,0,-10.5),Vector3(-2.53,0,-10.73)],"living and kitchen"):
		return false
	if !await route([Vector3(-2.63,0,-12.02),Vector3(-.66,0,-12.02),Vector3(-.65,0,-11.03),Vector3(.83,0,-11.02),Vector3(.83,0,-12.76),
		Vector3(2.38,0,-12.77)],"bath access"):
		return false
	if !await route([Vector3(.83,0,-12.76),Vector3(.78,0,-11.7),Vector3(.71,0,-9.27),
		Vector3(2.65,0,-9.27),Vector3(.66,0,-9.27)],"master bedroom"):
		return false
	if !await route([Vector3(-.70,0,-11.66),Vector3(-.70,3.05,-16.96),
		Vector3(.83,3.05,-16.95),Vector3(.84,3.05,-10.93),
		Vector3(.56,3.05,-9.23),Vector3(-2.19,3.05,-9.23),Vector3(.56,3.05,-9.23),
		Vector3(2.55,3.05,-9.23),Vector3(2.59,3.05,-10.41)],"upstairs route and landings"):
		return false
	if game.artifacts["artifact_attic"] == "mask":
		if !await move(Vector3(2.61,3.05,-10.61),"attic artifact") or !await use("artifact_attic"):
			return false
	if !await route([Vector3(.65,3.05,-9.23),Vector3(.7,3.05,-5.75)],"attic playbill"):
		return false
	if !await use("playbill"):
		return false
	if !await route([Vector3(.82,3.05,-16.94),Vector3(-.70,3.05,-16.94),Vector3(-.70,0,-11.81),
		Vector3(-.70,0,-10.73),Vector3(.86,0,-10.73),Vector3(.86,0,-11.81),Vector3(.86,-3.05,-17.01),
		Vector3(.85,-3.05,-20.86),Vector3(-2.20,-3.05,-20.86),Vector3(-3.37,-3.05,-21.01)],"both descending flights"):
		return false
	if !await use("fuse"):
		return false
	if !await route([Vector3(-2.2,-3.05,-20.87),Vector3(.25,-3.05,-20.87),Vector3(.85,-3.05,-19.5),
		Vector3(2.88,-3.05,-18.62)],"cellar storage"):
		return false
	if game.artifacts["artifact_cellar"] == "mask":
		if !await use("artifact_cellar"):
			return false
	if !await route([Vector3(.75,-3.05,-19.5),Vector3(.75,-3.05,-21.66),Vector3(2.16,-3.05,-21.66),
		Vector3(2.16,-3.05,-24.12)],"generator alcove"):
		return false
	if !await use("generator") or !require(game.generator_active and game.mask_unsealed and game.loop_root.visible,"generator or conditional loop"):
		return false
	if !await route([Vector3(2.16,-3.05,-21.66),Vector3(.84,-3.05,-21.66),Vector3(.86,-3.05,-17.02),
		Vector3(.86,0,-11.83),Vector3(.65,0,-9.27),Vector3(2.59,0,-9.27)],"cellar ascent to safe bedroom"):
		return false
	if !require(game._inside_safe(game.player.position),"generator protection"):
		return false
	if !await route([Vector3(.67,0,-9.27),Vector3(.69,0,-5.57),Vector3(6.46,0,-5.66),
		Vector3(6.47,0,-4.37),Vector3(.72,0,-4.37)],"mask-only hallway loop"):
		return false
	print("PASS porch delivery, door collision, three floors, both stairs both ways, generator, mask loop and room access")
	return true

func chase_and_exit() -> bool:
	# Use a room-to-room route with a real blackout and physical ghost motion.
	game.player.position = Vector3(-3.73,0.02,-13.78)
	game.spirit.position = Vector3(.31,.02,-9.06)
	game.spirit.velocity = Vector3.ZERO
	game.remaining = .035
	await wait_frames(125)
	if !require(game.blackout and game.spirit.position.x<-.65 and game.spirit.position.z< -11.25 and !game.capture_started,
		"ghost did not use the kitchen doorway during blackout"):
		return false
	game.remaining = .015
	await wait_frames(5)
	if !require(!game.blackout and game.spirit.rig.global_basis.z.normalized().dot((game.spirit.position-game.player.position).normalized())>.75,
		"ghost did not stop and turn away at light return"):
		return false
	game.remaining = 300
	if !await move(Vector3(-2.88,0,-14.13),"rear keypad approach"):
		return false
	if !await use("keypad"):
		return false
	tap(KEY_4)
	tap(KEY_2)
	tap(KEY_6)
	tap(KEY_ENTER)
	if !require(!game.door_open and game.keypad_open and game.keypad_message=="Code rejected","invalid keypad code accepted"):
		return false
	tap(KEY_4)
	tap(KEY_2)
	tap(KEY_7)
	tap(KEY_ENTER)
	await wait_frames(30)
	if !require(game.door_open and game.door_body.collision_layer==0,"valid 427 code did not open exit"):
		return false
	if !await move(Vector3(-2.84,0,-16.59),"step outside the keypad exit"):
		return false
	print("PASS physical ghost pursuit through kitchen, light return, wrong keypad code, 427 and escape")
	return true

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
		await wait_frames(150)
		if !require(game.blackout and game.spirit.position.y*trial[2]>1.65 and !game.capture_started,
			"ghost did not navigate the authored staircase"):
			return false
		game.remaining = .015
		await wait_frames(3)
	game.player.position = Vector3(3.28,.012,-9.26)
	game.spirit.position = Vector3(1.13,.012,-9.26)
	game.remaining = .015
	await wait_frames(70)
	if !require(game.blackout and game._inside_safe(game.player.position) and game.spirit.position.x<1.68 and !game.capture_started,
		"generator did not protect the bedroom in blackout"):
		return false
	game.remaining = .015
	await wait_frames(4)
	print("PASS physical ghost navigation on both stair flights and generator safe room during blackout")
	return true

func capture_replay() -> bool:
	reload_current_scene()
	await scene_changed
	game = current_scene
	await wait_frames(4)
	if !await move(Vector3(0,0,-1.88),"capture run delivery") or !await use("couch"):
		return false
	if !await move(Vector3(-.43,0,-3.12),"capture run torch") or !await use("torch"):
		return false
	game.player.position = Vector3(.25,.02,-7.1)
	game.spirit.position = Vector3(.25,.02,-9.53)
	game.player.look_at(game.spirit.position)
	game.remaining = .02
	Input.action_press("walk_forward")
	for frame in 100:
		if game.capture_started:
			break
		await physics_frame
	Input.action_release("walk_forward")
	if !require(game.capture_started and game.scare_view != null and game.spirit.position.distance_to(game.player.position)<.56,
		"contact did not trigger the existing close-up"):
		return false
	await wait_frames(72)
	if !require(game.ended and game.hint.text == "R   Restart","capture did not end on black with restart"):
		return false
	tap(KEY_R)
	await scene_changed
	game = current_scene
	await wait_frames(4)
	if !require(!game.delivered and !game.mask_unsealed and game.front_leaf.visible,"restart retained a previous run"):
		return false
	print("PASS contact capture, actual model close-up and clean restart in the main scene")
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
			["Kitchen",Vector2(-4.46,-13.75)],["Living hall",Vector2(-4.7,-5.1)],["Bath",Vector2(4.07,-13.39)],
			["Master bedroom",Vector2(4.66,-8.38)],["Stair core",Vector2(.11,-15.3)],["Keypad exit",Vector2(-2.84,-16.28)],
			["Entry / couch",Vector2(-.04,-1.42)],["Porch",Vector2(.12,1.51)],["Torch",Vector2(-.95,-3.20)],
			["Central hall",Vector2(.09,-7.31)],["Mask loop",Vector2(2.52,-5.10)],["Painting",Vector2(.92,-10.73)],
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
		game.loop_root.hide()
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
	change_scene_to_file(scene_path)
	await scene_changed
	game = current_scene
	await wait_frames(4)
	if !require(!game.loop_root.visible and game.nav.is_point_disabled(43),"loop is accessible before the mask"):
		return
	if !await main_playthrough() or !await stair_pursuit() or !await chase_and_exit() or !await capture_replay():
		return
	if rendered:
		await overhead()
	quit()
