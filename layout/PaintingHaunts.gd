extends RefCounted

var _remaining := 0.0
var _active := false

func start() -> void:
	if !_active:
		_active = true
		_remaining = 5.0

func tick(delta: float, hearts: int) -> bool:
	if !_active:
		return false
	_remaining -= delta
	if _remaining > 0.0:
		return false
	_remaining = 13.0 if hearts == 3 else 10.0
	return true
