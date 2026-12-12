extends RefCounted

enum Cue { NONE, NOISE, APPARITION, SCARE }

const SCARE_SPACING := 42.0

var _cues: Array[Cue] = []
var _remaining := 0.0
var _scare_left := 0.0
var _active := false
var _rng := RandomNumberGenerator.new()

func start() -> void:
	if _active:
		return
	_active = true
	_rng.randomize()
	_remaining = _rng.randf_range(5.0,8.0)
	_scare_left = SCARE_SPACING

func tick(delta: float) -> Cue:
	if !_active:
		return Cue.NONE
	_remaining -= delta
	_scare_left = maxf(0.0,_scare_left-delta)
	if _remaining > 0.0:
		return Cue.NONE
	_remaining = _rng.randf_range(7.0,13.0)
	if _cues.is_empty():
		_cues.assign([Cue.NOISE,Cue.APPARITION])
		if _scare_left <= 0.0:
			_cues.append(Cue.SCARE)
	var index := _rng.randi_range(0,_cues.size()-1)
	var cue := _cues[index]
	_cues.remove_at(index)
	if cue == Cue.SCARE:
		_scare_left = SCARE_SPACING + _rng.randf_range(0.0,18.0)
	return cue
