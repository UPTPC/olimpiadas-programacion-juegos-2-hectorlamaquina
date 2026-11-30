class_name ShadowRig
extends Node3D
## Construye la silueta articulada y espasmódica de La Sombra en la esquina.

const VOID_SHADER := preload("res://shaders/entity_void.gdshader")

var _head: Node3D
var _time: float = 0.0


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.08, 0.11)
	mat.albedo_texture = load("res://assets/textures/shadow_bark/Diffuse.jpg") as Texture2D
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/shadow_bark/nor_gl.jpg") as Texture2D
	mat.normal_scale = 1.6
	mat.roughness_texture = load("res://assets/textures/shadow_bark/Rough.jpg") as Texture2D
	mat.roughness = 1.0
	mat.uv1_scale = Vector3(1.5, 1.5, 1.5)
	mat.uv1_triplanar = true
	mat.emission_enabled = true
	mat.emission = Color(0.08, 0.12, 0.24)
	mat.emission_energy_multiplier = 0.35

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.82, 0.9, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.65, 0.8, 1.0)
	eye_mat.emission_energy_multiplier = 4.2

	# Torso delgado y encorvado
	var torso := _part(CapsuleMesh.new(), mat, Vector3(0, 0.05, 0))
	(torso.mesh as CapsuleMesh).radius = 0.14
	(torso.mesh as CapsuleMesh).height = 1.25
	torso.scale = Vector3(1.1, 1.0, 0.6)
	add_child(torso)

	# Piernas largas
	for side in [-1.0, 1.0]:
		var leg := _part(CylinderMesh.new(), mat, Vector3(side * 0.09, -0.62, 0))
		(leg.mesh as CylinderMesh).top_radius = 0.045
		(leg.mesh as CylinderMesh).bottom_radius = 0.025
		(leg.mesh as CylinderMesh).height = 0.95
		add_child(leg)

		# Brazos largos colgantes con garras
		var arm := _part(CylinderMesh.new(), mat, Vector3(side * 0.20, -0.08, 0.06))
		(arm.mesh as CylinderMesh).top_radius = 0.032
		(arm.mesh as CylinderMesh).bottom_radius = 0.016
		(arm.mesh as CylinderMesh).height = 1.05
		arm.rotation = Vector3(-0.18, 0, side * 0.12)
		add_child(arm)

	# Cabeza espasmódica
	_head = Node3D.new()
	_head.position = Vector3(0, 0.74, 0.08)
	add_child(_head)

	var skull := _part(SphereMesh.new(), mat, Vector3.ZERO)
	(skull.mesh as SphereMesh).radius = 0.13
	(skull.mesh as SphereMesh).height = 0.30
	skull.scale = Vector3(0.75, 1.15, 0.95)
	_head.add_child(skull)

	for side in [-1.0, 1.0]:
		var eye := _part(SphereMesh.new(), eye_mat, Vector3(side * 0.048, 0.02, 0.115))
		(eye.mesh as SphereMesh).radius = 0.011
		(eye.mesh as SphereMesh).height = 0.022
		_head.add_child(eye)


func _process(delta: float) -> void:
	_time += delta
	if _head:
		var twitch: float = 0.22 if fmod(_time, 2.3) < 0.12 else 0.0
		_head.rotation.z = sin(_time * 2.2) * 0.14 + twitch
		_head.rotation.x = 0.18 + sin(_time * 3.1) * 0.06


func _part(m: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = m
	inst.material_override = mat
	inst.position = pos
	return inst
