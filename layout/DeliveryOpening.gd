extends RefCounted

signal warning_started
signal failure_started
signal torch_restored

enum Phase { BEFORE_DELIVERY, COUNTDOWN, FIRST_ENCOUNTER, COMPLETE }

const FAILURE_AT := 60.0
const WARNING_AT := 55.0
const TIME_EPSILON := 0.00000001

var phase := Phase.BEFORE_DELIVERY
var elapsed := 0.0
var _warned := false

func begin() -> bool:
	if phase != Phase.BEFORE_DELIVERY:
		return false
	phase = Phase.COUNTDOWN
	return true

func advance(delta: float, encounter_seconds: float) -> void:
	if phase != Phase.COUNTDOWN and phase != Phase.FIRST_ENCOUNTER:
		return
	elapsed += delta
	if phase == Phase.COUNTDOWN:
		if !_warned and elapsed + TIME_EPSILON >= WARNING_AT:
			_warned = true
			warning_started.emit()
		if elapsed + TIME_EPSILON >= FAILURE_AT:
			elapsed = maxf(elapsed,FAILURE_AT)
			phase = Phase.FIRST_ENCOUNTER
			failure_started.emit()
	if phase == Phase.FIRST_ENCOUNTER and elapsed + TIME_EPSILON >= FAILURE_AT + encounter_seconds:
		end_encounter()

func end_encounter() -> void:
	if phase == Phase.FIRST_ENCOUNTER:
		phase = Phase.COMPLETE
		torch_restored.emit()

func torch_flickers_off() -> bool:
	if phase != Phase.COUNTDOWN or elapsed < WARNING_AT:
		return false
	var until_failure := FAILURE_AT-elapsed
	return fposmod(until_failure,.68) < .08 or (until_failure < 1.3 and fposmod(until_failure,.23) < .06)
