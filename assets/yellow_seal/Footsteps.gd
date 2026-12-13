extends RefCounted

const ROOT := "res://assets/yellow_seal/Audio/"
const SURFACES := ["wood_boards","wood_stairs","concrete","rubble","tile"]

var surface := "wood_boards"
var _bank := {}
var _previous := -1


func load_samples() -> void:
	for floor_name in SURFACES:
		for pace in ["walk","run"]:
			var takes: Array[AudioStream] = []
			for index in range(1,5):
				takes.append(load(ROOT+"foot_%s_%s_%02d.wav" % [floor_name,pace,index]))
			_bank[Vector2i(SURFACES.find(floor_name),int(pace=="run"))] = takes


func next_step(body: CharacterBody3D, running: bool) -> AudioStream:
	var floor_ray := PhysicsRayQueryParameters3D.create(
		body.global_position+Vector3.UP*.28,body.global_position-Vector3.UP*.53,1,[body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(floor_ray)
	if !hit.is_empty():
		surface = hit.collider.get_meta("footstep_surface","wood_boards")
	var takes: Array[AudioStream] = _bank[Vector2i(SURFACES.find(surface),int(running))]
	_previous = (_previous+randi_range(1,takes.size()-1))%takes.size()
	return takes[_previous]
