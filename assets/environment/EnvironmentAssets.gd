@tool
extends RefCounted

const MODELS = {
	"Small window": "res://assets/environment/04 Shared/Small window.glb",
	"Large window": "res://assets/environment/04 Shared/Large window.glb",
	"Interior door": "res://assets/environment/04 Shared/Interior door.glb",
	"Interior door alternate": "res://assets/environment/04 Shared/Interior door alternate.glb",
	"Double entrance door": "res://assets/environment/04 Shared/Double entrance door.glb",
	"Ceiling light": "res://assets/environment/04 Shared/Ceiling light.glb",
	"Storage trunk - open": "res://assets/environment/03 First floor - Storage/Storage trunk - open.glb",
	"Broken shelf": "res://assets/environment/03 First floor - Storage/Broken shelf.glb",
	"Storage trunk - closed": "res://assets/environment/03 First floor - Storage/Storage trunk - closed.glb",
	"Bookcase with books": "res://assets/environment/03 First floor - Storage/Bookcase with books.glb",
	"Storage drawers": "res://assets/environment/03 First floor - Storage/Storage drawers.glb",
	"Book stack": "res://assets/environment/03 First floor - Storage/Book stack.glb",
	"Bin": "res://assets/environment/03 First floor - Storage/Bin.glb",
	"Small storage shelf": "res://assets/environment/03 First floor - Storage/Small storage shelf.glb",
	"Large storage shelf": "res://assets/environment/03 First floor - Storage/Large storage shelf.glb",
	"Cardboard box group": "res://assets/environment/01 Basement/Cardboard box group.glb",
	"Barrel - recolor to rusty steel": "res://assets/environment/01 Basement/Barrel - recolor to rusty steel.glb",
	"Family photo frame - replace insert": "res://assets/environment/01 Basement/Family photo frame - replace insert.glb",
	"Electric generator - hatch not included": "res://assets/environment/01 Basement/Electric generator - hatch not included.glb",
	"Loose pipe": "res://assets/environment/01 Basement/Loose pipe.glb",
	"Rubble cluster": "res://assets/environment/01 Basement/Rubble cluster.glb",
	"Open cardboard box": "res://assets/environment/01 Basement/Open cardboard box.glb",
	"Pizza box": "res://assets/environment/05 Gameplay/Pizza box.glb",
	"Flashlight - retro": "res://assets/environment/05 Gameplay/Flashlight - retro.glb",
	"Exit key": "res://assets/environment/05 Gameplay/Exit key.glb",
	"Battery": "res://assets/environment/05 Gameplay/Battery.glb",
	"Rusty fridge": "res://assets/environment/02 Ground floor/Kitchen and dining/Rusty fridge.glb",
	"Plate": "res://assets/environment/02 Ground floor/Kitchen and dining/Plate.glb",
	"Oven": "res://assets/environment/02 Ground floor/Kitchen and dining/Oven.glb",
	"Kitchen sink": "res://assets/environment/02 Ground floor/Kitchen and dining/Kitchen sink.glb",
	"Fridge backup": "res://assets/environment/02 Ground floor/Kitchen and dining/Fridge backup.glb",
	"Dining table": "res://assets/environment/02 Ground floor/Kitchen and dining/Dining table.glb",
	"Dining chair": "res://assets/environment/02 Ground floor/Kitchen and dining/Dining chair.glb",
	"Dining chair alternate": "res://assets/environment/02 Ground floor/Kitchen and dining/Dining chair alternate.glb",
	"Broken dining chair": "res://assets/environment/02 Ground floor/Kitchen and dining/Broken dining chair.glb",
	"Wardrobe": "res://assets/environment/02 Ground floor/Bedroom/Wardrobe.glb",
	"Table lamp": "res://assets/environment/02 Ground floor/Bedroom/Table lamp.glb",
	"Stained mattress": "res://assets/environment/02 Ground floor/Bedroom/Stained mattress.glb",
	"Nightstand": "res://assets/environment/02 Ground floor/Bedroom/Nightstand.glb",
	"Dresser": "res://assets/environment/02 Ground floor/Bedroom/Dresser.glb",
	"Double bed": "res://assets/environment/02 Ground floor/Bedroom/Double bed.glb",
	"Curtains": "res://assets/environment/02 Ground floor/Bedroom/Curtains.glb",
	"Closet with clothes": "res://assets/environment/02 Ground floor/Bedroom/Closet with clothes.glb",
	"Worn couch - pizza drop": "res://assets/environment/02 Ground floor/Hall/Worn couch - pizza drop.glb",
	"Rug": "res://assets/environment/02 Ground floor/Hall/Rug.glb",
	"Floor lamp": "res://assets/environment/02 Ground floor/Hall/Floor lamp.glb",
	"Dried plant pot": "res://assets/environment/02 Ground floor/Hall/Dried plant pot.glb",
	"Couch backup": "res://assets/environment/02 Ground floor/Hall/Couch backup.glb",
	"Coffee table": "res://assets/environment/02 Ground floor/Hall/Coffee table.glb",
	"Candles": "res://assets/environment/02 Ground floor/Hall/Candles.glb",
	"Armchair": "res://assets/environment/02 Ground floor/Hall/Armchair.glb",
	"Washbasin": "res://assets/environment/02 Ground floor/Bathroom/Washbasin.glb",
	"Towel rack": "res://assets/environment/02 Ground floor/Bathroom/Towel rack.glb",
	"Toilet": "res://assets/environment/02 Ground floor/Bathroom/Toilet.glb",
	"Mirror": "res://assets/environment/02 Ground floor/Bathroom/Mirror.glb",
	"Bathtub": "res://assets/environment/02 Ground floor/Bathroom/Bathtub.glb",
}
const TEXTURES = "res://assets/environment/07 Surface textures/"
static var scenes := {}
static var boxes := {}
static var finishes := {}
var grid: AStarGrid2D
var dressing
var visual_reset
var clearance_shape = SphereShape3D.new()

func _init(occupancy: AStarGrid2D = null, decor = null):
	clearance_shape.radius = 0.16
	grid = occupancy
	dressing = decor

# Accumulate transforms through all nodes, including the instance root.
static func _measure(node: Node, parent: Transform3D, parts: Array):
	var transform = parent * node.transform if node is Node3D else parent
	if node is MeshInstance3D and node.mesh:
		parts.append(transform * node.mesh.get_aabb())
	for child in node.get_children():
		_measure(child,transform,parts)

static func _finish(material: StandardMaterial3D, prop: String) -> StandardMaterial3D:
	var key = [material,prop]
	if finishes.has(key):
		return finishes[key]
	var result: StandardMaterial3D = material.duplicate()
	result.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	result.roughness = maxf(result.roughness,0.82)
	result.metallic = minf(result.metallic,0.18)
	var name = material.resource_name.to_lower()
	if prop == "Pizza box":
		result.albedo_color = Color("d4b487")
	elif result.albedo_texture:
		result.albedo_color *= Color("e9ddd0")
	elif name == "glass" and prop.ends_with("window"):
		result.albedo_color = Color("30364b")
		result.emission_enabled = false
		result.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	else:
		var original = result.albedo_color
		var grey = original.get_luminance()
		result.albedo_color = original.lerp(Color(grey,grey,grey,original.a),0.48) * Color("d8c4ac")
		if name.contains("wood") or prop in ["Coffee table","Interior door","Interior door alternate","Dining table","Large window","Small window"]:
			if !name.contains("metal"):
				result.albedo_texture = load(TEXTURES+"Peeling wood.png")
				result.uv1_triplanar = true
				result.uv1_world_triplanar = true
				result.uv1_scale = Vector3(1.4,1.4,1.4)
				result.albedo_color = Color("b4987c")
		elif prop in ["Oven","Kitchen sink","Armchair","Dresser","Nightstand","Double bed"]:
			result.albedo_texture = load(TEXTURES+"Brushed basement concrete.png")
			result.uv1_triplanar = true
			result.uv1_world_triplanar = true
			result.uv1_scale = Vector3(1.7,1.7,1.7)
			result.albedo_color = result.albedo_color.lightened(0.21)
	finishes[key] = result
	return result

func place(parent: Node3D, prop: String, base: Vector3, axis: int, metres: float, yaw := 0.0, solid := false, contact := false) -> Node3D:
	if !scenes.has(prop):
		scenes[prop] = load(MODELS[prop])
	var source: Node3D = scenes[prop].instantiate()
	if !boxes.has(prop):
		var parts := []
		_measure(source,Transform3D.IDENTITY,parts)
		var combined: AABB = parts[0]
		for box in parts:
			combined = combined.merge(box)
		boxes[prop] = combined
	var bounds: AABB = boxes[prop]
	var factor = metres/bounds.size[axis]
	var size = bounds.size*factor
	var pivot = Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	var root = Node3D.new()
	root.name = prop
	root.set_meta("model",prop)
	root.set_meta("size",size)
	parent.add_child(root,true)
	root.position = base
	root.rotation.y = deg_to_rad(yaw)
	root.add_child(source)
	source.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor),-pivot*factor) * source.transform
	if visual_reset == null or !visual_reset.replace_fixture(root,source,prop,size):
		var meshes = source.find_children("*","MeshInstance3D",true,false)
		if source is MeshInstance3D:
			meshes.append(source)
		for mesh in meshes:
			for i in mesh.mesh.get_surface_count():
				var mat = mesh.get_active_material(i)
				if mat is StandardMaterial3D:
					mesh.set_surface_override_material(i,_finish(mat,prop))
	if solid:
		var body = StaticBody3D.new()
		var collider = CollisionShape3D.new()
		var shape = BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		collider.position.y = size.y/2
		root.add_child(body)
		body.add_child(collider)
		if grid:
			_mark_grid(base,size,root.rotation.y)
	if contact and dressing:
		dressing.anchor(base, root.rotation.y)
		dressing.pool(size.x+0.48,size.z+0.48,base.y>=0.02)
	return root

func _mark_grid(base: Vector3, size: Vector3, yaw: float):
	# Include the ghost's clearance, also where a box crosses an edge between cells.
	var inverse = Basis(Vector3.UP,-yaw)
	var reach = ceili(maxf(size.x,size.z)+1)
	var centre = Vector2i(roundi(base.x),roundi(-base.z))
	for y in range(centre.y-reach,centre.y+reach+1):
		for x in range(centre.x-reach,centre.x+reach+1):
			var cell = Vector2i(x,y)
			if !grid.is_in_boundsv(cell):
				continue
			var local = inverse * (Vector3(x,base.y,-y)-base)
			if absf(local.x) <= size.x*0.5+0.44 and absf(local.z) <= size.z*0.5+0.44:
				grid.set_point_solid(cell)

# Find the actual highest triangle below a vertical probe, independent of pivots.
static func surface_y(model: Node3D, x: float, z: float) -> float:
	var best = -INF
	var origin = Vector3(x,model.global_position.y+10,z)
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		var local = mesh.global_transform.affine_inverse()
		var a = local*origin
		var b = local*(origin+Vector3.DOWN*20)
		var tris = mesh.mesh.get_faces()
		for i in range(0,tris.size(),3):
			var hit = Geometry3D.segment_intersects_triangle(a,b,tris[i],tris[i+1],tris[i+2])
			if hit != null:
				best = maxf(best,(mesh.global_transform*hit).y)
	return best

# A player can stand beside an angled chair while rounding to a blocked tile.
# Join that position to a nearby grid point using the actual furniture colliders.
func clear_segment(space: PhysicsDirectSpaceState3D, start: Vector3, end: Vector3, exclude: RID) -> bool:
	var query = PhysicsShapeQueryParameters3D.new()
	query.shape = clearance_shape
	query.exclude = [exclude]
	query.transform.origin = start + Vector3.UP*0.32
	query.motion = end-start
	return space.cast_motion(query)[0] >= 0.9999

func nearby_cell(space: PhysicsDirectSpaceState3D, position: Vector3, ignore: RID) -> Vector2i:
	var centre = Vector2i(roundi(position.x),roundi(-position.z))
	var best = centre
	var distance = INF
	for dy in range(-2,3):
		for dx in range(-2,3):
			var cell = centre+Vector2i(dx,dy)
			if !grid.is_in_boundsv(cell) or grid.is_point_solid(cell):
				continue
			var point = Vector3(cell.x,0,-cell.y)
			var candidate = point.distance_squared_to(position)
			if candidate < distance and clear_segment(space,position,point,ignore):
				best = cell
				distance = candidate
	return best
