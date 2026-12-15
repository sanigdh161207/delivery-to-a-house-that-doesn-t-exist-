extends RefCounted

const EYE_HEIGHT := 1.55
const BASE_FOV := 77.0
const WALK_STEP_LENGTH := .94
const RUN_STEP_LENGTH := 1.16
const TORCH_REST := Vector2(.041,-.049)

var tension := 0.0
var stride_phase := 0.0
var breath_phase := 0.0
var gait := 0.0
var hand_offset := Vector3.ZERO
var hand_tilt := Vector3.ZERO
var torch_recoil := 0.0
var motion_blur := Vector2.ZERO
var _torch_knock_left := 0.0
var _last_aim := Vector2.ZERO
var _torch_lag := Vector2.ZERO
var _step_length := WALK_STEP_LENGTH
var _rest_time := .25

func knock_torch() -> void:
	_torch_knock_left = .38


func update(dt: float, camera: Camera3D, beam: SpotLight3D, travel: float, sprint: bool, pressure: float, hit_roll: float, effects := 1.0) -> void:
	tension = lerpf(tension,pressure,1.0-exp(-dt*(5.0 if pressure > tension else 1.6)))
	var speed := travel/dt
	gait = lerpf(gait,clampf(speed/2.18,0.0,1.0),1.0-exp(-dt*10.0))
	var stride := lerpf(WALK_STEP_LENGTH,RUN_STEP_LENGTH,smoothstep(2.18,3.45,speed))
	_step_length = lerpf(_step_length,stride,1.0-exp(-dt*10.0))
	# After a stop, plant the leading foot in the first few centimetres.
	# Keep the regular distance between heel strikes while walking or turning.
	if speed < .05:
		_rest_time += dt
	else:
		if _rest_time >= .20:
			var next_heel := PI if stride_phase < PI else TAU
			stride_phase = next_heel - .04*PI/_step_length
		_rest_time = 0.0
	stride_phase = fposmod(stride_phase + travel*PI/_step_length,TAU)
	breath_phase = fposmod(breath_phase + dt*TAU*lerpf(.21,.49,tension),TAU)
	var breath := sin(breath_phase)
	# The camera settles at each heel strike, with one lateral sway per pair of steps.
	var step := -cos(stride_phase*2.0)
	var sway := sin(stride_phase)
	var weight := gait*(1.18 if sprint else 1.0)
	var rise := step*.013*weight+breath*lerpf(.0025,.008,tension)
	var eye := Vector3(sway*.013*weight*effects,EYE_HEIGHT+rise*effects,0)
	camera.position = camera.position.lerp(eye,1.0-exp(-dt*15.0))
	camera.rotation.z = lerpf(camera.rotation.z,(-sway*.006*weight + hit_roll)*effects,1.0-exp(-dt*14.0))
	var sprint_fov := 2.1*smoothstep(2.18,3.45,speed) if sprint else 0.0
	camera.fov = lerpf(camera.fov,BASE_FOV+sprint_fov*effects,1.0-exp(-dt*6.5))

	var aim := Vector2(camera.rotation.x,camera.global_rotation.y)
	var turn := Vector2(angle_difference(_last_aim.x,aim.x),angle_difference(_last_aim.y,aim.y))
	_last_aim = aim
	_torch_lag = ((_torch_lag-turn*.52)*exp(-dt*19.0)).clamp(Vector2(-.08,-.105),Vector2(.08,.105))
	var carry := Vector2(-step*.012*weight + breath*.005*tension,sway*.012*weight)
	_torch_knock_left = maxf(0.0,_torch_knock_left-dt)
	var recoil := Vector2(-.45,.35)*smoothstep(0.0,.38,_torch_knock_left)
	var direction := TORCH_REST + (_torch_lag + carry + recoil)*effects
	beam.rotation = Vector3(direction.x,direction.y,0.0)

	torch_recoil = smoothstep(0.0,.38,_torch_knock_left)
	var hand_position := Vector3(sway*.020*weight,-step*.019*weight+breath*.005,-absf(step)*.013*weight)
	hand_offset = hand_offset.lerp(hand_position,1.0-exp(-dt*22.0))
	var hand_angles := Vector3(carry.x,carry.y,step*.018*weight)
	hand_tilt = hand_tilt.lerp(hand_angles,1.0-exp(-dt*20.0))
	var moving := clampf(speed/3.45,0.0,1.0)
	var smear := Vector2(clampf(turn.y*61.0,-2.6,2.6),clampf(-turn.x*61.0,-1.8,1.8))
	smear += Vector2(sway*.38,1.02)*moving
	motion_blur = motion_blur.lerp(smear,1.0-exp(-dt*15.0))
