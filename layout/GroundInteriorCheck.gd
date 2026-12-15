extends SceneTree

const HOUSE := preload("res://layout/BlueprintHouse.tscn")
const FURNITURE := [
	"Living/WestArmchair", "Living/EastArmchair", "Living/SideSofa", "Foyer/HallwayCouch", "Foyer/PizzaTable", "Porch/NoteTable",
	"Kitchen/DiningTable", "Living/CoffeeTable", "Hall/LinenShelf", "Store/Shelves",
	"Store/Boxes", "Bedroom/Wardrobe", "Hall/TorchTable",
]

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	change_scene_to_packed(HOUSE)
	await scene_changed
	await physics_frame
	await physics_frame
	var house := current_scene as Node3D
	var space := house.get_world_3d().direct_space_state
	# Test the return at the entrance, both sides of the stairwell, the foyer
	# partition and the exterior seam at the joint between the two floors.
	for segment in [
		[Vector3(1.65,1.18,-.93), Vector3(1.65,1.18,-1.65)],
		[Vector3(4.50,-.20,-2.00), Vector3(4.50,-.20,-3.42)],
		[Vector3(1.20,1.60,-3.45), Vector3(2.00,1.60,-3.45)],
		[Vector3(4.59,-1.49,-3.80), Vector3(4.59,-1.49,-4.60)],
		[Vector3(4.40,-.065,-1.55), Vector3(4.40,-.065,-.95)],
	]:
		var ray := PhysicsRayQueryParameters3D.create(segment[0],segment[1],1)
		if space.intersect_ray(ray).is_empty():
			failures.append("Open wall at %s" % segment[0])
	for path in FURNITURE:
		check_furniture(house.floor_props.Ground.get_node(path),space)
	for reason in failures:
		printerr(reason)
	if failures.is_empty():
		print("PASS ground-floor wall continuity, imported furniture finishes and collision clearances")
	quit(0 if failures.is_empty() else 1)

func check_furniture(prop: Node3D,space: PhysicsDirectSpaceState3D) -> void:
	var visual := prop.get_node("Model") as Node3D
	if !visual.scene_file_path.ends_with(".glb"):
		failures.append("%s needs its imported model" % prop.name)
	var textured := false
	for mesh: MeshInstance3D in visual.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var finish := mesh.get_active_material(surface) as StandardMaterial3D
			if finish and finish.albedo_texture:
				textured = true
	if !textured:
		failures.append("%s lost its textured finish" % prop.name)
	var collider := prop.get_node("Body/Bounds") as CollisionShape3D
	var probe := BoxShape3D.new()
	# Allow contact with the floor and a small tolerance for flush joints.
	probe.size = (collider.shape as BoxShape3D).size - Vector3.ONE*.02
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = collider.global_transform
	query.exclude = [(collider.get_parent() as StaticBody3D).get_rid()]
	query.collision_mask = 1
	for hit in space.intersect_shape(query):
		failures.append("%s overlaps %s" % [prop.name,hit.collider.get_path()])
