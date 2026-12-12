extends SceneTree

var game

func _initialize():
	call_deferred("run")

func require(ok: bool, message: String):
	if ok:
		return
	printerr("FAIL ",message," at ",game.player.position)
	quit(1)
	await process_frame

func walk_to(goal: Vector3, label: String):
	Input.action_press("walk_forward")
	var reached := false
	for i in 260:
		var delta: Vector3 = goal - game.player.position
		if Vector2(delta.x,delta.z).length() < 0.24 and absf(delta.y) < 0.26:
			reached = true
			break
		game.player.look_at(Vector3(goal.x,game.player.position.y,goal.z),Vector3.UP)
		await physics_frame
	Input.action_release("walk_forward")
	await require(reached,label)

func graph_route(from: Vector3, to: Vector3, label: String):
	var a: int = game.branches.graph.get_closest_point(from)
	var b: int = game.branches.graph.get_closest_point(to)
	var route: PackedVector3Array = game.branches.graph.get_point_path(a,b)
	await require(route.size() > 1,label)

func server_route(from: Vector3, to: Vector3, label: String):
	var nav_map: RID = game.get_world_3d().navigation_map
	var route: PackedVector3Array = NavigationServer3D.map_get_path(nav_map,from,to,true)
	await require(route.size() > 1,label + " NavigationRegion3D")

func run():
	change_scene_to_file("res://House.tscn")
	await scene_changed
	game = current_scene
	await physics_frame
	await physics_frame
	var nav_map: RID = game.get_world_3d().navigation_map
	for i in 30:
		await physics_frame
	await graph_route(Vector3(5,0,-3),Vector3(5,0,-19),"hall to kitchen")
	await graph_route(Vector3(5,0,-3),Vector3(18,0,-5),"bedroom doorway")
	await graph_route(Vector3(5,0,-3),Vector3(18,0,-11),"bathroom doorway")
	await graph_route(Vector3(5,0,-3),Vector3(-11,3,-4),"upstairs navigation")
	await graph_route(Vector3(5,0,-3),Vector3(-11,-3,-4),"basement navigation")
	await graph_route(Vector3(5,0,-3),Vector3(5,0,-22),"back exit navigation")
	await server_route(Vector3(5,0,-3),Vector3(5,0,-19),"hall to kitchen")
	await server_route(Vector3(5,0,-3),Vector3(18,0,-5),"bedroom")
	await server_route(Vector3(5,0,-3),Vector3(18,0,-11),"bathroom")
	await server_route(Vector3(5,0,-3),Vector3(-11,3,-4),"upstairs")
	await server_route(Vector3(5,0,-3),Vector3(-11,-3,-4),"basement")
	game.spirit.position = Vector3(0,0,-3)
	game.player.position = Vector3(-11,3,-4)
	for i in 100:
		game.hunt(1.0/60.0)
	await require(game.spirit.position.y > 0.15,"ghost climbs up stair")
	game.spirit.position = Vector3(0,0,-6)
	game.player.position = Vector3(-11,-3,-4)
	game.repath = 0
	for i in 100:
		game.hunt(1.0/60.0)
	await require(game.spirit.position.y < -0.15,"ghost descends to basement")
	# The note test covers the first interaction. Open the delivery door here.
	game.target = "."
	game.interact()
	game.player.position = Vector3(8,0,-4)
	await walk_to(Vector3(12,0,-4),"hall to east passage")
	await walk_to(Vector3(12,0,-12),"east passage")
	await walk_to(Vector3(9,0,-12),"dining side opening")
	game.player.position = Vector3(12,0,-5)
	await walk_to(Vector3(16,0,-5),"bedroom door")
	game.player.position = Vector3(12,0,-11)
	await walk_to(Vector3(16,0,-11),"bathroom door")
	game.player.position = Vector3(1,0,-3)
	await walk_to(Vector3(-1,0,-3),"up stair entry")
	await walk_to(Vector3(-7,3,-3),"up stair flight")
	await walk_to(Vector3(-9,3,-3),"upstairs landing")
	game.player.position = Vector3(1,0,-6)
	await walk_to(Vector3(-1,0,-6),"down stair entry")
	await walk_to(Vector3(-7,-3,-6),"down stair flight")
	await walk_to(Vector3(-9,-3,-6),"basement landing")
	game.player.position = Vector3(12,0,-game.branches.kitchen_row-4)
	await walk_to(Vector3(9,0,-game.branches.kitchen_row-4),"kitchen side opening")
	game.disturb("a")
	for i in 30:
		await physics_frame
	await require(game.branches.kitchen_row == 24,"room expansion kept branch anchors")
	await graph_route(Vector3(5,0,-3),Vector3(5,0,-27),"expanded kitchen")
	await server_route(Vector3(5,0,-3),Vector3(5,0,-27),"expanded kitchen")
	game.stage = 4
	game.timer = 1000
	game.charge = 1000
	game.build()
	for i in 5:
		await physics_frame
	game.player.position = game.points.E + Vector3(0,0,1.55)
	game.cam.look_at(game.points.E + Vector3(0,1.62,0.5))
	await physics_frame
	await physics_frame
	await require(game.focus.update(game.cam,game.player,game.stage,false) == "E","back door focus")
	game.target = "E"
	game.interact()
	await require(game.ended and game.hint.text.contains("OUTSIDE"),"back exit interaction")
	print("PASS Step 2: loop, bedroom, bathroom, both stair flights, both landings, navigation and back exit")
	quit()
