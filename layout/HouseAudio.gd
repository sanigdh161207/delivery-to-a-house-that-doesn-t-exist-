extends Node3D

@export var door_creak: AudioStream
@export var electrical_hum: AudioStream
@export var house_tone: AudioStream
@export var pizza_set_down: AudioStream
@export var disappearing_door: AudioStream
@export var paper_rustle: AudioStream
@export var battery_insert: AudioStream
@export var mask_lift: AudioStream
@export var wine_lift: AudioStream
@export var seal_touch: AudioStream
@export var generator_panel: AudioStream
@export var torch_warning: AudioStream
@export var capture_scream: AudioStream
@export var apparition_sting: AudioStream
@export var basement_drip: AudioStream
@export var courier_breath: Array[AudioStream] = []
@export var torch_flicker: AudioStream
@export var torch_cut: AudioStream
@export var torch_return: AudioStream
@export var entity_footsteps: AudioStream
@export var distant_whisper: AudioStream
@export var container_open: AudioStream
@export var artifact_activation: AudioStream
@export var painting_placement: AudioStream
@export var keypad_click: AudioStream
@export var keypad_rejected: AudioStream
@export var keypad_unlocked: AudioStream
@export var ending_cancelled: AudioStream
@export var ending_completed: AudioStream

var _caught := AudioStreamPlayer.new()
var _apparition := AudioStreamPlayer3D.new()
var _prop := AudioStreamPlayer3D.new()
var _hum := AudioStreamPlayer3D.new()
var _close := AudioStreamPlayer.new()
var _room := AudioStreamPlayer.new()
var _detail := AudioStreamPlayer.new()
var _duck: Tween

func _ready() -> void:
	add_child(_apparition)
	_apparition.stream = apparition_sting
	_apparition.unit_size = 3.8
	_apparition.max_distance = 12.0
	add_child(_caught)
	_caught.stream = capture_scream
	add_child(_prop)
	_prop.unit_size = 1.7
	_prop.max_distance = 10.0
	_prop.volume_db = -7.0
	add_child(_hum)
	_hum.unit_size = 2.5
	_hum.max_distance = 8.0
	_hum.volume_db = -20.0
	_hum.finished.connect(_hum.play)
	add_child(_close)
	_close.volume_db = -9.0
	add_child(_detail)
	add_child(_room)
	_room.volume_db = -28.0
	_room.stream = house_tone
	_room.finished.connect(_room.play)

func spatial(sample: AudioStream, origin: Vector3, gain := -7.0) -> void:
	if sample == null:
		return
	_prop.global_position = origin
	_prop.stream = sample
	_prop.volume_db = gain
	# Start just before the impact in the supplied disappearing-door recording.
	_prop.play(.128 if sample == disappearing_door else 0.0)

func glimpse(origin: Vector3, gain: float) -> void:
	if apparition_sting == null:
		return
	_apparition.global_position = origin
	_apparition.volume_db = gain
	_apparition.play()

func caught(fatal: bool) -> void:
	if capture_scream == null:
		return
	_apparition.stop()
	_caught.stop()
	_caught.volume_db = -39.0 if fatal else -44.0
	_caught.play()

func scare_playing() -> bool:
	return _caught.playing or _apparition.playing

func nearby(sample: AudioStream, gain := -9.0) -> void:
	if sample == null:
		return
	_close.stream = sample
	_close.volume_db = gain
	_close.play()

func detail(sample: AudioStream, gain: float) -> void:
	if sample == null:
		return
	_detail.stream = sample
	_detail.volume_db = gain
	_detail.play()

func start_room() -> void:
	if _room.stream != null and DisplayServer.get_name() != "headless":
		_room.play()

func power_at(origin: Vector3) -> void:
	# The headless Dummy mixer never needs the continuous room-tone playback.
	if electrical_hum == null or DisplayServer.get_name() == "headless":
		return
	_hum.global_position = origin
	_hum.stream = electrical_hum
	_hum.play()

func cut_power() -> void:
	_room.stop()
	_hum.stop()

func duck_power(seconds: float) -> void:
	if !_hum.playing:
		return
	if is_instance_valid(_duck):
		_duck.kill()
	_duck = create_tween()
	_duck.tween_property(_hum,"volume_db",-45.0,.12)
	_duck.tween_interval(seconds)
	_duck.tween_property(_hum,"volume_db",-20.0,.52)

func stop() -> void:
	_caught.stop()
	_apparition.stop()
	if is_instance_valid(_duck):
		_duck.kill()
	_prop.stop()
	_hum.stop()
	_close.stop()
	_detail.stop()
	_room.stop()

func _exit_tree() -> void:
	stop()
