extends RefCounted

enum Cue { NONE, PEEK, CRAWL, FACE, SWIPE, DROP, RISE }

const FULL_HEALTH := [Cue.PEEK,Cue.CRAWL]
const LAST_HEART := [Cue.FACE,Cue.SWIPE,Cue.DROP,Cue.RISE]
const OPENING_DELAY := 12.0
const FULL_INTERVAL := 28.0
const CRITICAL_INTERVAL := 36.0
const PAINTING_DISCOUNT := 6.0
const FOCUS_TIME := .30
const PROBE_INTERVAL := .15
const AIM_DOT := .994 # About six degrees around the start of the aim hold.

var remaining := OPENING_DELAY
var _full_index := 0
var _critical_index := 0
var _focus_time := 0.0
var _probe_left := 0.0
var _overdue := 0.0
var _fallback_probe := false
var _aim := Vector3.ZERO

func advance(dt: float, hearts: int, lit: bool, free: bool, heading: Vector3, painting: bool) -> Cue:
	if dt > 0.0 and lit and hearts in [1,3]:
		var interval := CRITICAL_INTERVAL if hearts == 1 else FULL_INTERVAL
		var elapsed := dt * (interval/(interval-PAINTING_DISCOUNT) if painting else 1.0)
		var before := remaining
		remaining = maxf(0.0,remaining-elapsed)
		if remaining <= 0.0:
			_overdue += dt * (1.0-before/elapsed)
	if !lit or !free or remaining > 0.0 or hearts not in [1,3]:
		_focus_time = 0
		return Cue.NONE
	if _aim.dot(heading) < AIM_DOT:
		_aim = heading
		_focus_time = 0
		return Cue.NONE
	_focus_time += dt
	_probe_left = maxf(0.0,_probe_left-dt)
	if _focus_time < FOCUS_TIME or _probe_left > 0.0:
		return Cue.NONE
	_probe_left = PROBE_INTERVAL
	if hearts == 1:
		return LAST_HEART[_critical_index]
	# A crossing needs a long, clear hallway. Let a doorway carry the beat
	# if the player has spent some time on a different floor.
	if _overdue > 7.0:
		_fallback_probe = !_fallback_probe
		if _fallback_probe:
			return FULL_HEALTH[1-_full_index]
	return FULL_HEALTH[_full_index]

func holding_for_scare() -> bool:
	return remaining <= 1.5 and _overdue <= 5.0

func presented(cue: Cue) -> void:
	if cue in FULL_HEALTH:
		_full_index = 1-FULL_HEALTH.find(cue)
		remaining = FULL_INTERVAL
	else:
		_critical_index = (_critical_index+1)%LAST_HEART.size()
		remaining = CRITICAL_INTERVAL
	_overdue = 0
	_focus_time = 0

func after_hit() -> void:
	remaining = maxf(remaining,8.0)
	_focus_time = 0
	_overdue = 0
