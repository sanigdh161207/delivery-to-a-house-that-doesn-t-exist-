@tool
extends Node3D

# Standalone 6 x 6 metre rooms. The opening faces +Z and can be joined to a hall.
@export_enum("Bedroom","Bathroom","Basement") var room_type = 0
const Manager = preload("res://assets/environment/EnvironmentAssets.gd")

func _ready():
	var manager = Manager.new()
	var folder = Manager.TEXTURES
	var floor_finish = StandardMaterial3D.new()
	floor_finish.albedo_texture = load(folder+("Brushed basement concrete.png" if room_type>0 else "Worn pine floor.png"))
	floor_finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	floor_finish.uv1_scale = Vector3(9,6,1)
	var wall_finish = StandardMaterial3D.new()
	wall_finish.albedo_color = [Color("876e60"),Color("69756d"),Color("605b5c")][room_type]
	match room_type:
		0:
			manager.place(self,"Double bed",Vector3(-0.85,0,-1.26),Vector3.AXIS_Z,2.05,0,true)
			var nightstand = manager.place(self,"Nightstand",Vector3(0.51,0,-1.91),Vector3.AXIS_Y,0.62,0,true)
			manager.place(self,"Table lamp",nightstand.position+Vector3.UP*0.62,Vector3.AXIS_Y,0.43)
			manager.place(self,"Dresser",Vector3(2.37,0,-0.39),Vector3.AXIS_Y,1.02,-90,true)
			manager.place(self,"Closet with clothes",Vector3(-2.24,0,1.24),Vector3.AXIS_X,1.75,90,true)
		1:
			manager.place(self,"Bathtub",Vector3(-2.17,0,-1.43),Vector3.AXIS_Z,1.7,0,true)
			manager.place(self,"Washbasin",Vector3(1.95,0,-2.49),Vector3.AXIS_Y,0.92,0,true)
			manager.place(self,"Mirror",Vector3(1.95,1.15,-2.86),Vector3.AXIS_Y,0.79)
			manager.place(self,"Toilet",Vector3(2.39,0,0.14),Vector3.AXIS_Y,0.79,-90,true)
			manager.place(self,"Towel rack",Vector3(-2.86,1.17,0.53),Vector3.AXIS_X,0.77,90)
		2:
			manager.place(self,"Broken shelf",Vector3(-1.55,0,-2.54),Vector3.AXIS_Y,1.77,90,true)
			manager.place(self,"Cardboard box group",Vector3(1.76,0,-2.03),Vector3.AXIS_Y,1.23,14,true)
			manager.place(self,"Open cardboard box",Vector3(1.25,0,-1.24),Vector3.AXIS_X,0.51,8)
			manager.place(self,"Barrel - recolor to rusty steel",Vector3(-2.3,0,0.25),Vector3.AXIS_X,0.82,0,true)
			manager.place(self,"Loose pipe",Vector3(-2.19,0,1.33),Vector3.AXIS_Z,0.85,9)
	manager.place(self,"Ceiling light",Vector3(0,2.56,0),Vector3.AXIS_Y,0.44)
	_panel(Vector3(0,-0.06,0),Vector3(6,0.12,6),floor_finish)
	_panel(Vector3(0,3.04,0),Vector3(6,0.08,6),wall_finish)
	for side in [-1,1]:
		_panel(Vector3(side*2.96,1.5,0),Vector3(0.08,3,6),wall_finish)
		_panel(Vector3(side*1.75,1.5,2.96),Vector3(2.5,3,0.08),wall_finish)
	_panel(Vector3(0,1.5,-2.96),Vector3(5.84,3,0.08),wall_finish)
	_panel(Vector3(0,2.7,2.96),Vector3(1,0.6,0.08),wall_finish)

func _panel(at: Vector3,size: Vector3,finish: Material):
	var body = StaticBody3D.new()
	add_child(body)
	body.position = at
	var visual = MeshInstance3D.new()
	visual.mesh = BoxMesh.new()
	visual.mesh.size = size
	visual.material_override = finish
	body.add_child(visual)
	var collision = CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = size
	body.add_child(collision)
