extends RefCounted

const ROOT := "res://assets/yellow_seal/Audio/"
const SURFACES := ["wood_boards","wood_stairs","concrete","rubble","tile"]

var surface := "wood_boards"
var _bank := {}
var _previous := -1
var _walk_index := -1
var _walk_takes: Array[AudioStream] = [
	preload("res://assets/audio/Courier/courier_01.wav"),
	preload("res://assets/audio/Courier/courier_02.wav"),
	preload("res://assets/audio/Courier/courier_03.wav"),
	preload("res://assets/audio/Courier/courier_04.wav"),
	preload("res://assets/audio/Courier/courier_05.wav"),
]


func attack_offset(sample: AudioStream) -> float:
	# These two recordings have a soft lead-in before the sole lands.
	if sample == _walk_takes[1]:
		return .038
	if sample == _walk_takes[3]:
		return .066
	return 0.0


func load_samples() -> void:
	for floor_name in SURFACES:
		var takes: Array[AudioStream] = []
		for index in range(1,5):
			takes.append(load(ROOT+"foot_%s_run_%02d.wav" % [floor_name,index]))
		_bank[floor_name] = takes


func next_step(body: CharacterBody3D, running: bool) -> AudioStream:
	var floor_ray := PhysicsRayQueryParameters3D.create(
		body.global_position+Vector3.UP*.28,body.global_position-Vector3.UP*.53,1,[body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(floor_ray)
	if !hit.is_empty():
		surface = hit.collider.get_meta("footstep_surface","wood_boards")
	if !running:
		_walk_index = (_walk_index+randi_range(1,_walk_takes.size()-1))%_walk_takes.size()
		return _walk_takes[_walk_index]
	var takes: Array[AudioStream] = _bank.get(surface,_bank["wood_boards"])
	_previous = (_previous+randi_range(1,takes.size()-1))%takes.size()
	return takes[_previous]
