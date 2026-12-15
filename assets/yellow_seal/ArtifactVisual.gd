extends Node3D

const Bounds = preload("res://assets/environment/EnvironmentAssets.gd")
const MODELS := {
	"generator": preload("res://assets/yellow_seal/Models/generator.glb"),
	"mask": preload("res://assets/yellow_seal/Models/pallid_mask.glb"),
	"wine": preload("res://assets/yellow_seal/Models/sealed_wine.glb"),
	"painting": preload("res://assets/yellow_seal/Models/torn_painting.glb"),
	"seal": preload("res://assets/yellow_seal/Models/yellow_seal.glb"),
}
const AURA := {
	"generator": Color("f2ba46"), "mask": Color("c5cbdc"),
	"wine": Color("bc6854"), "painting": Color("e8ac65"), "seal": Color("f6b94b"),
}
const WORLD_HEIGHT := {"mask": .25, "wine": .30, "painting": .30}
const HAND_HEIGHT := {"mask": .17, "wine": .19, "painting": .21}

static var _bounds_cache := {}
var display_size := Vector3.ZERO
var artifact := ""
var _materials: Array[StandardMaterial3D] = []
var _pulse: Tween
var _energy := .065
var _dark := false


func fit(item: String, height: float, yaw := 0.0) -> void:
	artifact = item
	rotation.y = yaw
	var model: Node3D = MODELS[item].instantiate()
	if !_bounds_cache.has(item):
		var parts := []
		Bounds._measure(model,Transform3D.IDENTITY,parts)
		var merged: AABB = parts.front()
		for part in parts:
			merged = merged.merge(part)
		_bounds_cache[item] = merged
	var bounds: AABB = _bounds_cache[item]
	var factor := height/bounds.size.y
	display_size = bounds.size*factor
	add_child(model)
	model.transform = Transform3D(Basis.from_scale(Vector3.ONE*factor),-bounds.get_center()*factor)*model.transform
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.lod_bias = .7
		for index in mesh.mesh.get_surface_count():
			var original := mesh.get_active_material(index) as StandardMaterial3D
			if original == null:
				continue
			var material := original.duplicate() as StandardMaterial3D
			if mesh.mesh is ArrayMesh and (mesh.mesh.surface_get_format(index) & Mesh.ARRAY_FORMAT_COLOR) != 0:
				material.vertex_color_use_as_albedo = true
			material.roughness = maxf(material.roughness,.82)
			material.metallic = minf(material.metallic,.12)
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
			material.emission_enabled = true
			material.emission = AURA[item]
			mesh.set_surface_override_material(index,material)
			_materials.append(material)
	add_to_group("artifact_visuals")
	_set_glow(_energy)


func affix_seal() -> void:
	var seal = get_script().new()
	seal.name = "ArtifactSeal"
	add_child(seal)
	seal.position = Vector3(display_size.x*.23,display_size.y*.18,display_size.z*.55+.016)
	if artifact == "wine":
		seal.position.y = display_size.y*.31
	elif artifact == "mask":
		seal.position.x = display_size.x*.40
		seal.position.y = display_size.y*.28
	seal.fit("seal",display_size.y*(.33 if artifact == "generator" else .37))

	seal.set_dark(_dark)

func set_dark(dark: bool) -> void:
	_dark = dark
	_set_glow(_energy)


func pulse(soft := false) -> void:
	if is_instance_valid(_pulse):
		_pulse.kill()
	_set_glow(.24 if soft else .46)
	_pulse = create_tween().set_trans(Tween.TRANS_SINE)
	_pulse.tween_method(_set_glow,_energy,.065,.66)


func _set_glow(energy: float) -> void:
	_energy = energy
	for material in _materials:
		material.emission_energy_multiplier = minf(energy,.012) if _dark else energy
