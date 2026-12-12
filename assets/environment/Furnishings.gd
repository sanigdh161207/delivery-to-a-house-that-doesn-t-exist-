extends RefCounted

var assets
const X = Vector3.AXIS_X
const Y = Vector3.AXIS_Y
const Z = Vector3.AXIS_Z

func _init(manager):
	assets = manager

func decorate(world, section, row, stage, decor):
	var z = -float(row)
	assets.place(world,"Ceiling light",Vector3(4.5,2.56,z-3.25),Y,0.44)
	if section == 0:
		assets.place(world,"Ceiling light",Vector3(5,2.54,1.8),Y,0.46)
	match section:
		0: living(world,stage,decor)
		1:
			window(world,Vector3(0.59,1.03,z-3.2),90)
			table_setting(world,Vector3(5,0.021,z-2.0),true)
		2:
			assets.place(world,"Broken shelf",Vector3(4,0.021,z-1.35),Y,1.65,0,true,true)
			assets.place(world,"Storage trunk - closed",Vector3(6.65,0.021,z-4.65),X,1.13,5,true,true)
			assets.place(world,"Cardboard box group",Vector3(8,0,z-4.7),Y,1.07,12,true,true)
			assets.place(world,"Storage drawers",Vector3(3.08,0,z-6.18),Y,0.68,0,true,true)
		3:
			window(world,Vector3(9.42,1.1,z-4.4),-90)
			assets.place(world,"Rusty fridge",Vector3(1.42,0,z-5.93),Y,1.9,-90,true,true)
			assets.place(world,"Kitchen sink",Vector3(2.48,0,z-6.0),Y,1.32,0,true,true)
			assets.place(world,"Oven",Vector3(3.35,0,z-6.0),Y,0.94,0,true,true)
			table_setting(world,Vector3(6.42,0.021,z-3.52),false)

func window(world,base,yaw):
	assets.place(world,"Large window",base,X,1.74,yaw)

func living(world,stage,decor):
	window(world,Vector3(5,1.0,-6.41),0)
	var couch = assets.place(world,"Worn couch - pizza drop",Vector3(2,0,-2.5),Z,1.90,0,true,true)
	var seat = assets.surface_y(couch,2.1,-2.15)
	assert(is_finite(seat))
	decor.incident(stage,seat)
	if stage>=2:
		assets.place(world,"Pizza box",Vector3(2.1,seat+0.002,-2.15),X,0.35,90)
	assets.place(world,"Armchair",Vector3(2.55,0,-5.7),X,1.05,24,true,true)
	var table = assets.place(world,"Coffee table",Vector3(3.33,0.021,-3.88),Y,0.43,10,true,true)
	var top = table.position.y + table.get_meta("size").y
	assets.place(world,"Candles",Vector3(3.44,top,-3.85),X,0.18)
	assets.place(world,"Dried plant pot",Vector3(3.12,top,-3.96),Y,0.24)
	assets.place(world,"Floor lamp",Vector3(1.04,0,-3.98),Y,1.53,0,false,true)

func table_setting(world,base,large):
	var table = assets.place(world,"Dining table",base,Y,0.75,0,true,true)
	var front = base+Vector3(-0.61,0,0.92)
	assets.place(world,"Dining chair",front,Y,1.02,180,true,true)
	assets.place(world,"Broken dining chair",base+Vector3(0.88,0,-0.96),Y,1.02,-21,true,true)
	if large:
		assets.place(world,"Dining chair",base+Vector3(-0.79,0,-0.88),Y,1.02,-7,true,true)
	for delta in [Vector2(-0.62,0.34),Vector2(0.72,-0.32),Vector2(-0.44,-0.28)]:
		var pos = base+Vector3(delta.x,0.75,delta.y)
		assets.place(world,"Plate",pos,X,0.255)
	assets.place(world,"Candles",base+Vector3(0.08,0.75,0.07),X,0.19)

func closed_door(world,p):
	# The panel fits the existing casing. Keep collision and prompt coordinates
	# owned by the house, including its original doorway depth.
	assets.place(world,"Interior door",p+Vector3(0,0,0.38),Y,2.405)
