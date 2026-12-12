extends Node3D

@export var door_creak: AudioStream
@export var electrical_hum: AudioStream
@export var torch_flicker: AudioStream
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

var _prop := AudioStreamPlayer3D.new()
var _hum := AudioStreamPlayer3D.new()
var _close := AudioStreamPlayer.new()
var _duck: Tween

func _ready() -> void:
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

func spatial(sample: AudioStream, origin: Vector3) -> void:
	if sample == null:
		return
	_prop.global_position = origin
	_prop.stream = sample
	_prop.play()

func nearby(sample: AudioStream) -> void:
	if sample == null:
		return
	_close.stream = sample
	_close.play()

func power_at(origin: Vector3) -> void:
	if electrical_hum == null:
		return
	_hum.global_position = origin
	_hum.stream = electrical_hum
	_hum.play()

func cut_power() -> void:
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
	if is_instance_valid(_duck):
		_duck.kill()
	_prop.stop()
	_hum.stop()
	_close.stop()
