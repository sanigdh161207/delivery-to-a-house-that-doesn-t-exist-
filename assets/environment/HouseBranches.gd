extends RefCounted

# Grey-box branches remain separate from the authored delivery and blackout route.
# Furniture is instanced through EnvironmentAssets, while walls, navigation and
# interaction anchors stay owned by the house.
var house: Node3D
var world: Node3D
var nav_parent: Node3D
var grid: AStarGrid2D
var assets
var graph := AStar3D.new()
var ids := {}
var next_id := 1
var kitchen_row := 16

func _init(owner: Node3D, scene: Node3D, occupancy: AStarGrid2D, manager):
	house = owner
	world = scene
	grid = occupancy
	assets = manager

func _box(at: Vector3, size: Vector3, colour: String, solid := false):
	return house.box(world, at, size, colour, solid)

func _wall_cell(x: int, z: int, base_y: float, style: String, visual_top := 0.0):
	house.wall(Vector3(x, base_y + 1.25, -z), Vector3(1, 2.5, 1), style, visual_top)

func _nav_region(label: String, centre: Vector3, width: float, depth: float):
	var region := NavigationRegion3D.new()
	region.name = label
	var mesh := NavigationMesh.new()
	mesh.vertices = PackedVector3Array([
		Vector3(-width * 0.5, 0, -depth * 0.5),
		Vector3(-width * 0.5, 0, depth * 0.5),
		Vector3(width * 0.5, 0, depth * 0.5),
		Vector3(width * 0.5, 0, -depth * 0.5),
	])
	mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	region.navigation_mesh = mesh
	region.position = centre
	nav_parent.add_child(region)
	return region

func _link(label: String, a: Vector3, b: Vector3):
	var link := NavigationLink3D.new()
	link.name = label
	link.bidirectional = true
	link.start_position = a
	link.end_position = b
	nav_parent.add_child(link)

func _anchor(label: String, at: Vector3):
	var marker := Marker3D.new()
	marker.name = label
	world.add_child(marker)
	marker.position = at

func _stair_nav(lane: int, sign: float):
	var region := NavigationRegion3D.new()
	region.name = "Up flight navigation" if sign > 0 else "Down flight navigation"
	var mesh := NavigationMesh.new()
	mesh.vertices = PackedVector3Array([
		Vector3(-0.55,0,-lane-0.38),
		Vector3(-0.55,0,-lane+0.38),
		Vector3(-7.45,sign*3,-lane+0.38),
		Vector3(-7.45,sign*3,-lane-0.38),
	])
	mesh.add_polygon(PackedInt32Array([0,1,2,3]))
	region.navigation_mesh = mesh
	nav_parent.add_child(region)

func _floor_room(x0: int, x1: int, z0: int, z1: int, level: float, colour: String, style: String, door_z: int = -1):
	var centre := Vector3((x0 + x1) * 0.5, level, -(z0 + z1) * 0.5)
	_box(centre + Vector3.DOWN * 0.06, Vector3(x1 - x0 + 1, 0.12, z1 - z0 + 1), colour)
	_box(centre + Vector3.UP * 2.54, Vector3(x1 - x0 + 1, 0.1, z1 - z0 + 1), "3d3b3e")
	for x in range(x0, x1 + 1):
		_wall_cell(x, z0 - 1, level, style)
		_wall_cell(x, z1 + 1, level, style)
	for z in range(z0, z1 + 1):
		if x1 != -8 or z != door_z:
			_wall_cell(x1 + 1, z, level, style)
		if x0 != 15:
			_wall_cell(x0 - 1, z, level, style)

func build(rooms: Array, last_row: int):
	kitchen_row = last_row
	# The east passage joins the hall, dining and kitchen; its two side doors
	# lead to optional rooms and remain clear during room reconstruction.
	var end_z := kitchen_row + 4
	var length := end_z - 4 + 1
	_box(Vector3(12, -0.06, -(4 + end_z) * 0.5), Vector3(3, 0.12, length), "574439")
	_box(Vector3(12, 3.05, -(4 + end_z) * 0.5), Vector3(3, 0.1, length), "393b41")
	for z in range(4, end_z + 1):
		for x in range(11, 14):
			grid.set_point_solid(Vector2i(x, z), false)
		if z not in [5, 11]:
			_wall_cell(14, z, 0.0, "passage", 0.5)
	for x in range(11, 14):
		_wall_cell(x, 3, 0.0, "passage", 0.5)
		_wall_cell(x, end_z + 1, 0.0, "passage", 0.5)
	_floor_room(15,21,3,7,0.0,"4c3c35","bedroom",5)
	_floor_room(15,21,10,14,0.0,"596069","bath",11)
	for pair in [[15,21,3,7], [15,21,10,14]]:
		for z in range(pair[2], pair[3] + 1):
			for x in range(pair[0], pair[1] + 1):
				grid.set_point_solid(Vector2i(x,z), false)
	for z in [5, 11]:
		grid.set_point_solid(Vector2i(14,z), false)
		house.walls.doorway(house,world,Vector3(14,0,-z),PI/2,3.0,"passage")
		house.sign_at("BEDROOM" if z == 5 else "BATH", Vector3(13.46,2.47,-z)).rotation.y = -PI/2
	assets.place(world,"Wardrobe",Vector3(20.2,0,-3.9),Vector3.AXIS_Y,2.0,90,true)
	assets.place(world,"Double bed",Vector3(18.2,0,-6.0),Vector3.AXIS_X,1.65,0,true)
	assets.place(world,"Washbasin",Vector3(20.5,0,-10.8),Vector3.AXIS_Y,0.87,0,true)
	assets.place(world,"Bathtub",Vector3(19.2,0,-13.1),Vector3.AXIS_X,1.5,0,true)
	assets.place(world,"Toilet",Vector3(16.0,0,-13.0),Vector3.AXIS_Y,0.8,180,true)
	_stairs_and_levels()
	_anchor("BedroomAnchor",Vector3(18,0,-5))
	_anchor("BathroomAnchor",Vector3(18,0,-11))
	_anchor("KitchenBackExitAnchor",Vector3(5,0,-kitchen_row-7))
	_make_graph()

func build_navigation(rooms: Array, last_row: int, destination: Node3D):
	nav_parent = destination
	var end_z := last_row + 4
	_nav_region("East passage navigation", Vector3(12,0,-(4+end_z)*0.5), 2.35, end_z - 4 + 0.7)
	_nav_region("Bedroom navigation",Vector3(18,0,-5),6.35,4.35)
	_nav_region("Bathroom navigation",Vector3(18,0,-12),6.35,4.35)
	for lane in [3,6]:
		var sign := 1.0 if lane == 3 else -1.0
		_stair_nav(lane,sign)
		_link("%s stair entrance" % ("Up" if sign > 0 else "Down"), Vector3(0.9,0,-lane), Vector3(-1.2,0,-lane))
	for level in [3.0,-3.0]:
		var name := "Upstairs storeroom" if level > 0 else "Basement generator"
		_nav_region(name+" navigation",Vector3(-11,level,-4.5),6.35,5.35)
		_link(name+" landing",Vector3(-7,level,-(3 if level > 0 else 6)),Vector3(-8.2,level,-(3 if level > 0 else 6)))
	for i in rooms.size():
		_nav_region("%s navigation %d" % [house.NAMES[rooms[i]],i], Vector3(5,0,-i*8-3.5), 8.35, 6.35)
		if i > 0:
			var x: int = [8,2,8][rooms[i-1]]
			_link("Interior passage %d" % i, Vector3(x,0,-i*8+1.4), Vector3(x,0,-i*8-1.4))
	for z in [4,12,end_z]:
		_link("East opening %d" % z, Vector3(9.2,0,-z), Vector3(11.2,0,-z))
	for z in [5,11]:
		_link("Side room %d" % z, Vector3(12.2,0,-z), Vector3(15.2,0,-z))
	_link("Kitchen back exit", Vector3(5,0,-last_row-6), Vector3(5,0,-last_row-7))

func _stairs_and_levels():
	# Independent up and down flights occupy one left-side stair core.
	# Step meshes are visual; floor elevation follows the same continuous slope.
	_box(Vector3(0.72,0.66,-4.65),Vector3(0.22,1.32,0.22),"59412f")
	_box(Vector3(0.72,1.35,-4.65),Vector3(0.34,0.12,0.34),"342820")
	for lane in [3, 6]:
		var sign := 1.0 if lane == 3 else -1.0
		house.walls.doorway(house,world,Vector3(0,0,-lane),PI/2,3.0,"hall")
		house.visual_reset.stairs(world,lane,sign > 0)
		_box(Vector3(-0.75,-0.07,-lane),Vector3(0.5,0.14,1),"574439")
		_box(Vector3(-7.25,sign*3-0.07,-lane),Vector3(0.5,0.14,1),"574439")
		var soffit: MeshInstance3D = _box(Vector3(-4,sign*1.5+2.5,-lane),Vector3(6.8,0.14,1),"3d3b3e")
		soffit.rotation.z = atan(-sign * 0.5)
		for z in [lane - 1, lane + 1]:
			for x in range(-7, 0):
				house.wall(Vector3(x, sign * 1.5 + 1.25, -z), Vector3(1, 5.5, 1), "stair")
	var upper := Vector3(-11,3,-4.5)
	var lower := Vector3(-11,-3,-4.5)
	for level in [3.0,-3.0]:
		var floor_colour := "54473e" if level > 0 else "3c4144"
		_floor_room(-14,-8,2,7,level,floor_colour,"upstairs" if level > 0 else "basement",3 if level > 0 else 6)
		# Open the wall at the stair landing; the other floor's landing remains sealed.
	assets.place(world,"Broken shelf",upper+Vector3(-2.2,0,-1.3),Vector3.AXIS_Y,1.7,90)
	assets.place(world,"Storage trunk - closed",upper+Vector3(1.7,0,-1.5),Vector3.AXIS_X,1.05)
	assets.place(world,"Electric generator - hatch not included",lower+Vector3(-2.1,0,-1.1),Vector3.AXIS_Y,0.8,90)
	assets.place(world,"Loose pipe",lower+Vector3(1.5,0,-1.3),Vector3.AXIS_X,1.1)
	_anchor("UpstairsStorageAnchor",upper)
	_anchor("GeneratorAnchor",lower+Vector3(-2.1,0,-1.1))
	_anchor("InspectionHatchAnchor",lower+Vector3(-2.1,1.0,-1.1))
	_house_labels()

func _house_labels():
	house.sign_at("STORAGE UP", Vector3(0.535,2.52,-3)).rotation.y = PI/2
	house.sign_at("BASEMENT DOWN", Vector3(0.535,2.52,-6)).rotation.y = PI/2
	house.sign_at("GENERATOR", Vector3(-11,-0.87,-4.5))

func elevation(at: Vector3) -> float:
	if at.x < -7.45 and at.x > -14.7 and at.z < -1.35 and at.z > -7.7:
		return 3.0 if at.y > 0 else -3.0
	if at.x <= -0.5 and at.x >= -7.45:
		if absf(at.z + 3.0) < 0.62:
			return clampf((-at.x - 1.0) * 0.5, 0.0, 3.0)
		if absf(at.z + 6.0) < 0.62:
			return -clampf((-at.x - 1.0) * 0.5, 0.0, 3.0)
	return 0.0

func _add(key: String, at: Vector3):
	ids[key] = next_id
	graph.add_point(next_id, at)
	next_id += 1

func _connect(a: String, b: String):
	if ids.has(a) and ids.has(b):
		graph.connect_points(ids[a],ids[b])

func _make_graph():
	graph.clear()
	ids.clear()
	next_id = 1
	for z in grid.region.size.y:
		for x in range(grid.region.size.x):
			if !grid.is_point_solid(Vector2i(x,z)):
				_add("g:%d:%d" % [x,z], Vector3(x,0,-z))
	for z in grid.region.size.y:
		for x in range(grid.region.size.x):
			var key := "g:%d:%d" % [x,z]
			if ids.has(key):
				_connect(key,"g:%d:%d" % [x+1,z])
				_connect(key,"g:%d:%d" % [x,z+1])
	for lane in [3,6]:
		var sign := 1.0 if lane == 3 else -1.0
		var prefix := "u" if sign > 0 else "d"
		for n in range(1,8):
			_add("%s:%d:%d" % [prefix,n,lane],Vector3(-n,sign*float(n-1)*0.5,-lane))
			if n > 1:
				_connect("%s:%d:%d" % [prefix,n-1,lane],"%s:%d:%d" % [prefix,n,lane])
		_connect("g:0:%d" % lane,"%s:1:%d" % [prefix,lane])
		for z in range(2,8):
			for x in range(-14,-7):
				_add("%s:%d:%d" % [prefix,x,z],Vector3(x,sign*3,-z))
		for z in range(2,8):
			for x in range(-14,-7):
				var key := "%s:%d:%d" % [prefix,x,z]
				_connect(key,"%s:%d:%d" % [prefix,x+1,z])
				_connect(key,"%s:%d:%d" % [prefix,x,z+1])
		_connect("%s:7:%d" % [prefix,lane],"%s:-8:%d" % [prefix,lane])
