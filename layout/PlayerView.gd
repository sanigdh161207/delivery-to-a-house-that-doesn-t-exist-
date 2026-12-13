extends RefCounted

const EYE_HEIGHT := 1.55
const TORCH_REST := Vector2(.041,-.049)

var tension := 0.0
var stride_phase := 0.0
var breath_phase := 0.0
var gait := 0.0
var _torch_knock_left := 0.0
var _last_aim := Vector2.ZERO
var _torch_lag := Vector2.ZERO

func knock_torch() -> void:
	_torch_knock_left = .38


func update(dt: float, camera: Camera3D, beam: SpotLight3D, travel: float, sprint: bool, pressure: float, hit_roll: float, effects := 1.0) -> void:
	tension = lerpf(tension,pressure,1.0-exp(-dt*(5.0 if pressure > tension else 1.6)))
	gait = lerpf(gait,clampf(travel/dt/3.0,0.0,1.0),1.0-exp(-dt*12.0))
	stride_phase = fposmod(stride_phase + travel*TAU/(1.78 if sprint else 1.56),TAU*2.0)
	breath_phase = fposmod(breath_phase + dt*TAU*lerpf(.22,.85,tension),TAU)
	var breath := sin(breath_phase)
	var step := sin(stride_phase)
	var sway := sin(stride_phase*.5)
	var weight := gait*(1.25 if sprint else 1.0)
	var rise := step*.025*weight+breath*lerpf(.003,.013,tension)
	var eye := Vector3(sway*.025*weight*effects,EYE_HEIGHT+rise*effects,0)
	camera.position = camera.position.lerp(eye,1.0-exp(-dt*18.0))
	camera.rotation.z = lerpf(camera.rotation.z,(-sway*.011*weight + hit_roll)*effects,1.0-exp(-dt*15.0))

	var aim := Vector2(camera.rotation.x,camera.global_rotation.y)
	var turn := Vector2(angle_difference(_last_aim.x,aim.x),angle_difference(_last_aim.y,aim.y))
	_last_aim = aim
	_torch_lag = ((_torch_lag-turn*.52)*exp(-dt*19.0)).clamp(Vector2(-.08,-.105),Vector2(.08,.105))
	var carry := Vector2(-step*.022*weight + breath*.009*tension,sway*.019*weight)
	_torch_knock_left = maxf(0.0,_torch_knock_left-dt)
	var recoil := Vector2(-.45,.35)*smoothstep(0.0,.38,_torch_knock_left)
	var direction := TORCH_REST + (_torch_lag + carry + recoil)*effects
	beam.rotation = Vector3(direction.x,direction.y,0.0)
