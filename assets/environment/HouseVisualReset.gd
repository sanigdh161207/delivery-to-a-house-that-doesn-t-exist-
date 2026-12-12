extends RefCounted
## Fits source meshes and materials to the house's existing collision and anchors.

const HOUSE = preload("res://assets/environment/visual_reset/HouseVisual.glb")
const INFILL = preload("res://assets/environment/visual_reset/EntranceInfill.glb")
const WALL_TINT := Color("c7b49d")
const FIXTURES := {
	"Worn couch - pizza drop": ["Sofa ", "Rolled sofa arm", "Uneven seat cushion", "Soft back cushion"],
	"Coffee table": ["Coffee table top", "Table tapered leg"],
	"Rusty fridge": ["Refrigerator body", "Fridge enamel door", "Fridge dark handle"],
	"Kitchen sink": ["Kitchen base cupboards", "Inset cupboard front", "Cupboard pull", "Laminate worktop", "Sink rim", "Sink bowl", "Tap vertical", "Tap spout"],
	"Dining table": ["Oval dining tabletop", "Dining pedestal", "Pedestal foot"],
	"Double bed": ["Bed wooden frame", "Bed mattress", "Headboard", "Heavy indigo coverlet", "Pillow"],
	"Wardrobe": ["Wardrobe carcass", "Wardrobe recessed front", "Hung work coat"],
	"Washbasin": ["Bathroom cabinet", "Bathroom basin"],
	"Electric generator - hatch not included": ["Generator casing", "Generator grille", "Generator louvre", "Generator hatch"],
	"Storage trunk - closed": ["Storage trunk", "Trunk lid"],
}
const SURFACE_SOURCES := {
	"boards": "Ground continuous floor",
	"vinyl": "Kitchen and dining vinyl",
	"tile": "Bathroom sheet flooring",
	"concrete": "Basement utility slab",
	"plaster": "Front wall",
	"oak": "Front jamb",
	"ceiling": "Main ceiling",
}

var source_parts: Dictionary = {}
var infill_parts: Dictionary = {}
var materials: Dictionary = {}
var finishes: Dictionary = {}
var fixture_parts: Dictionary = {}

func _init() -> void:
	_read(HOUSE, source_parts)
	_read(INFILL, infill_parts)

func _read(scene: PackedScene, parts: Dictionary) -> void:
	var instance := scene.instantiate() as Node3D
	_collect(instance, Transform3D.IDENTITY, parts)
	instance.free()

func _collect(node: Node3D, parent_transform: Transform3D, parts: Dictionary) -> void:
	var transform := parent_transform * node.transform
	if node is MeshInstance3D and node.mesh != null:
		var surface_materials: Array[Material] = []
		for index in node.mesh.get_surface_count():
			var material: Material = node.get_active_material(index)
			if material is StandardMaterial3D:
				if !materials.has(material):
					var finish := material.duplicate() as StandardMaterial3D
					finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
					finish.roughness = maxf(finish.roughness, 0.72)
					materials[material] = finish
				material = materials[material]
			surface_materials.append(material)
		parts[String(node.name)] = {
			"mesh": node.mesh, "transform": transform, "materials": surface_materials,
		}
	for child in node.get_children():
		if child is Node3D:
			_collect(child, transform, parts)

func surface(kind: String, tint := Color.WHITE) -> StandardMaterial3D:
	var key := kind + tint.to_html()
	if !finishes.has(key):
		var material := (source_parts[SURFACE_SOURCES[kind]].materials[0] as StandardMaterial3D).duplicate() as StandardMaterial3D
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * (0.72 if kind == "plaster" else (0.55 if kind in ["boards", "vinyl", "tile"] else 0.42))
		material.albedo_color *= tint
		finishes[key] = material
	return finishes[key]

func _matching(parts: Dictionary, prefixes: Array) -> Array:
	var names: Array = []
	for part in parts:
		for prefix in prefixes:
			if part.begins_with(prefix):
				names.append(part)
				break
	return names

func _mesh(parent: Node3D, parts: Dictionary, part_name: String, fit: Transform3D) -> void:
	var part: Dictionary = parts[part_name]
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = part.mesh
	node.transform = fit * part.transform
	for index in part.materials.size():
		node.set_surface_override_material(index, part.materials[index])
	parent.add_child(node)

func replace_fixture(root: Node3D, original: Node3D, prop: String, size: Vector3) -> bool:
	if !FIXTURES.has(prop):
		return false
	if !fixture_parts.has(prop):
		fixture_parts[prop] = _matching(source_parts, FIXTURES[prop])
	var names: Array = fixture_parts[prop]
	if names.is_empty():
		return false
	var yaw := PI / 2.0 + 0.2 if prop == "Worn couch - pizza drop" else 0.0
	var orient := Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO)
	var bounds := AABB()
	for part_name in names:
		var part: Dictionary = source_parts[part_name]
		var part_bounds: AABB = (orient * part.transform) * part.mesh.get_aabb()
		bounds = part_bounds if bounds.size == Vector3.ZERO else bounds.merge(part_bounds)
	var center := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	# Bounds match the old prop collider, so furniture stays out of the escape lane.
	var scale := size / bounds.size
	var fit := Transform3D(Basis.from_scale(scale), -center * scale) * orient
	var visual := Node3D.new()
	visual.name = "ResetVisual"
	root.add_child(visual)
	for part_name in names:
		_mesh(visual, source_parts, part_name, fit)
	root.remove_child(original)
	original.free()
	return true

func door(parent: Node3D, threshold: Vector3, is_front: bool, opened: bool) -> Node3D:
	var node := Node3D.new()
	node.name = "FrontDoorVisual" if is_front else "BackDoorVisual"
	node.position = threshold + Vector3(-0.46, 0, 0.48)
	parent.add_child(node)
	var source_hinge := Vector3(4.6, 0, 0) if is_front else Vector3(1.91, 0, -8.25)
	var inverse_hinge := Transform3D(Basis(Vector3.UP, 1.344 if is_front else 0.0), source_hinge).affine_inverse()
	var fit := Transform3D(Basis.from_scale(Vector3(1.0, 1.17, 0.82)), Vector3.ZERO) * inverse_hinge
	node.rotation.y = PI / 2.0 if opened else 0.0
	for part_name in _matching(source_parts, ["Entrance "] if is_front else ["BackExit "]):
		_mesh(node, source_parts, part_name, fit)
	return node

func front_frame(parent: Node3D) -> void:
	var node := Node3D.new()
	node.name = "FrontDoorFrame"
	parent.add_child(node)
	for side in [-1, 1]:
		var stretch := Vector3(0.95,1.17,0.55)
		var fit := Transform3D(Basis.from_scale(stretch),Vector3(5.0-5.06*stretch.x,0,side*0.48))
		for part_name in _matching(source_parts, ["Front jamb", "Front head", "Front wall lintel"]):
			_mesh(node,source_parts,part_name,fit)

func rug(parent: Node3D, center: Vector3) -> void:
	var part: Dictionary = source_parts["Living room rug"]
	var stretch := Vector3(1.6,1.0,1.6)
	var offset: Vector3 = center - part.transform.origin * stretch
	_mesh(parent,source_parts,"Living room rug",Transform3D(Basis.from_scale(stretch),offset))

func front_wall(parent: Node3D, threshold: Vector3) -> void:
	var node := Node3D.new()
	node.name = "FrontDoorInfill"
	node.position = threshold
	parent.add_child(node)
	# Match both visible faces of the retained one metre thick threshold.
	var plaster_fit := Transform3D(Basis.from_scale(Vector3(0.997, 3.0 / 2.066, 1.0 / 0.15)), Vector3(-5.06 * 0.997, 0, 0))
	_mesh(node, infill_parts, "EntranceInfill", plaster_fit)
	var face := node.get_child(0) as MeshInstance3D
	face.set_surface_override_material(0, surface("plaster", WALL_TINT))
	for side in [-1, 1]:
		var trim_fit := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.3)), Vector3(-5.06, 0, side * 0.496))
		_mesh(node, infill_parts, "EntranceInfillSkirting", trim_fit)
		(node.get_child(-1) as MeshInstance3D).set_surface_override_material(0, surface("oak"))

func stairs(parent: Node3D, lane: int, ascending: bool) -> void:
	var node := Node3D.new()
	node.name = "UpstairsVisual" if ascending else "BasementStairsVisual"
	parent.add_child(node)
	var direction := 1.0 if ascending else -1.0
	var slope_scale := 6.0 / 3.934
	var source_start := -0.785 if ascending else -4.719
	var fit := Transform3D(
		Basis(Vector3(0, 0, -direction * 0.94), Vector3(0, 3.0 / 2.86, 0), Vector3(direction * slope_scale, 0, 0)),
		Vector3(-1.0 - direction * slope_scale * source_start, -0.093, -lane + direction * 0.94 * 0.665)
	)
	var prefix := "Upper stair " if ascending else "Basement stair "
	for part_name in _matching(source_parts, [prefix]):
		_mesh(node, source_parts, part_name, fit)

func apply_shell(world: Node3D) -> void:
	for node in world.get_children():
		if !node is MeshInstance3D or !node.mesh is BoxMesh or !node.material_override is StandardMaterial3D:
			continue
		var color := (node.material_override as StandardMaterial3D).albedo_color.to_html(false)
		var size: Vector3 = node.mesh.size
		match color:
			"97735a", "617670", "775569", "677489", "493333", "69635b", "766b64", "777b82", "5f5854", "5c5350":
				node.material_override = surface("plaster", WALL_TINT if node.position.y >= 0.0 else Color("9c9a93"))
			"543729", "574439", "4c3c35", "54473e":
				node.material_override = surface("boards")
			"596069":
				node.material_override = surface("tile")
			"3c4144":
				node.material_override = surface("concrete")
			"493e40", "393b41", "3d3b3e":
				node.material_override = surface("ceiling", Color("b9b0a3"))
			"352222":
				node.mesh.size = Vector3(size.x, 0.144, size.z)
				node.position.y = 0.072
				node.material_override = surface("oak")

func flooring(node: MeshInstance3D) -> void:
	node.material_override = surface("vinyl")
