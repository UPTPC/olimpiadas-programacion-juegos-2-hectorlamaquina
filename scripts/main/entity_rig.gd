class_name EntityRig
extends Node3D
## Construye y evoluciona la anatomia 3D articulada de La Entidad a lo largo de los 5 Sellos.

const VOID_SHADER := preload("res://shaders/entity_void.gdshader")

var _void_mat: ShaderMaterial
var _bone_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D

var _head_pivot: Node3D
var _jaw_pivot: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _horns_group: Node3D
var _ribs_group: Node3D
var _extra_eyes_group: Node3D
var _time: float = 0.0
var _current_seal: int = 1


func _ready() -> void:
	_setup_materials()
	_build_anatomy()
	GameEvents.round_started.connect(_on_round_started)
	set_evolution(GameState.seal_level)


func _process(delta: float) -> void:
	_time += delta
	var c: float = float(_current_seal - 1) / 4.0
	if _head_pivot:
		var tilt_base: float = 0.0 if _current_seal < 2 else (0.18 + c * 0.14)
		_head_pivot.rotation.z = tilt_base + sin(_time * (0.9 + c)) * (0.03 + c * 0.04)
	if _jaw_pivot:
		var jaw_open: float = 0.04 if _current_seal < 2 else (0.18 + c * 0.25)
		_jaw_pivot.rotation.x = jaw_open + abs(sin(_time * 1.7)) * (0.02 + c * 0.06)
	if _left_arm and _right_arm:
		var reach: float = -0.15 - c * 0.42
		_left_arm.rotation.x = reach + sin(_time * 1.3) * 0.04
		_right_arm.rotation.x = reach - sin(_time * 1.3) * 0.04


func _on_round_started(seal_level: int, _target: int) -> void:
	set_evolution(seal_level)


func set_evolution(seal_level: int) -> void:
	_current_seal = clamp(seal_level, 1, 5)
	var c: float = float(_current_seal - 1) / 4.0
	if _void_mat:
		_void_mat.set_shader_parameter("corruption", 0.12 + c * 0.88)
	if _eye_mat:
		_eye_mat.emission_energy_multiplier = 3.2 + c * 4.0
	if _ribs_group:
		_ribs_group.visible = _current_seal >= 2
	if _horns_group:
		_horns_group.visible = _current_seal >= 3
		_horns_group.scale = Vector3.ONE * (0.75 + c * 0.45)
	if _extra_eyes_group:
		_extra_eyes_group.visible = _current_seal >= 4


func _setup_materials() -> void:
	_void_mat = ShaderMaterial.new()
	_void_mat.shader = VOID_SHADER
	_void_mat.set_shader_parameter("corruption", 0.12)

	_bone_mat = StandardMaterial3D.new()
	_bone_mat.albedo_color = Color(0.58, 0.52, 0.44)
	_bone_mat.roughness = 0.72

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(1.0, 0.18, 0.16)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(1.0, 0.08, 0.08)
	_eye_mat.emission_energy_multiplier = 3.2


func _build_anatomy() -> void:
	# Torso ahusado + manto oscuro
	var torso := _make_part(CapsuleMesh.new(), _void_mat, Vector3(0, -0.05, 0))
	(torso.mesh as CapsuleMesh).radius = 0.28
	(torso.mesh as CapsuleMesh).height = 1.15
	torso.scale = Vector3(1.15, 1.0, 0.65)
	add_child(torso)

	# Costillas oseas emergentes (visibles desde Sello 2)
	_ribs_group = Node3D.new()
	_ribs_group.visible = false
	add_child(_ribs_group)
	for i in range(4):
		for side in [-1.0, 1.0]:
			var rib := _make_part(CapsuleMesh.new(), _bone_mat, Vector3(side * 0.14, 0.16 - float(i) * 0.11, 0.13))
			(rib.mesh as CapsuleMesh).radius = 0.016
			(rib.mesh as CapsuleMesh).height = 0.24
			rib.rotation = Vector3(0.35, 0.0, side * 1.15)
			_ribs_group.add_child(rib)

	# Cuello alargado
	var neck := _make_part(CylinderMesh.new(), _void_mat, Vector3(0, 0.48, 0.02))
	(neck.mesh as CylinderMesh).top_radius = 0.075
	(neck.mesh as CylinderMesh).bottom_radius = 0.13
	(neck.mesh as CylinderMesh).height = 0.34
	neck.rotation.x = 0.14
	add_child(neck)

	# Cabeza craneal articulada
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0, 0.66, 0.06)
	add_child(_head_pivot)

	var cranium := _make_part(SphereMesh.new(), _void_mat, Vector3(0, 0.06, 0))
	(cranium.mesh as SphereMesh).radius = 0.18
	(cranium.mesh as SphereMesh).height = 0.38
	cranium.scale = Vector3(0.82, 1.12, 0.95)
	_head_pivot.add_child(cranium)

	# Mandibula articulada
	_jaw_pivot = Node3D.new()
	_jaw_pivot.position = Vector3(0, -0.05, 0.02)
	_head_pivot.add_child(_jaw_pivot)
	var jaw := _make_part(BoxMesh.new(), _void_mat, Vector3(0, -0.08, 0.05))
	(jaw.mesh as BoxMesh).size = Vector3(0.14, 0.14, 0.18)
	_jaw_pivot.add_child(jaw)

	# Cuencas y pupilas pequenas e inquietantes
	var socket_mat := StandardMaterial3D.new()
	socket_mat.albedo_color = Color(0.0, 0.0, 0.0)
	socket_mat.roughness = 1.0
	for side in [-1.0, 1.0]:
		var socket := _make_part(SphereMesh.new(), socket_mat, Vector3(side * 0.068, 0.06, 0.145))
		(socket.mesh as SphereMesh).radius = 0.036
		(socket.mesh as SphereMesh).height = 0.065
		_head_pivot.add_child(socket)

		var pupil := _make_part(SphereMesh.new(), _eye_mat, Vector3(side * 0.068, 0.06, 0.172))
		(pupil.mesh as SphereMesh).radius = 0.011
		(pupil.mesh as SphereMesh).height = 0.022
		_head_pivot.add_child(pupil)

	# Cuernos / corona osea (visibles desde Sello 3)
	_horns_group = Node3D.new()
	_horns_group.visible = false
	_head_pivot.add_child(_horns_group)
	for side in [-1.0, 1.0]:
		var horn := _make_part(CylinderMesh.new(), _bone_mat, Vector3(side * 0.11, 0.28, -0.02))
		(horn.mesh as CylinderMesh).top_radius = 0.005
		(horn.mesh as CylinderMesh).bottom_radius = 0.035
		(horn.mesh as CylinderMesh).height = 0.34
		horn.rotation = Vector3(-0.25, 0.0, -side * 0.42)
		_horns_group.add_child(horn)

	# Ojos adicionales en frente y torso (visibles desde Sello 4)
	_extra_eyes_group = Node3D.new()
	_extra_eyes_group.visible = false
	add_child(_extra_eyes_group)
	for pos in [Vector3(0, 0.80, 0.21), Vector3(-0.09, 0.22, 0.18), Vector3(0.09, 0.22, 0.18)]:
		var ex := _make_part(SphereMesh.new(), _eye_mat, pos)
		(ex.mesh as SphereMesh).radius = 0.013
		(ex.mesh as SphereMesh).height = 0.026
		_extra_eyes_group.add_child(ex)

	# Brazos largos con garras hacia la mesa
	_left_arm = _build_arm(-1.0)
	_right_arm = _build_arm(1.0)
	add_child(_left_arm)
	add_child(_right_arm)


func _build_arm(side: float) -> Node3D:
	var arm_pivot := Node3D.new()
	arm_pivot.position = Vector3(side * 0.32, 0.32, 0.02)

	var upper := _make_part(CapsuleMesh.new(), _void_mat, Vector3(side * 0.04, -0.24, 0.08))
	(upper.mesh as CapsuleMesh).radius = 0.065
	(upper.mesh as CapsuleMesh).height = 0.56
	upper.rotation.x = 0.35
	arm_pivot.add_child(upper)

	var fore := _make_part(CapsuleMesh.new(), _void_mat, Vector3(side * 0.02, -0.44, 0.34))
	(fore.mesh as CapsuleMesh).radius = 0.048
	(fore.mesh as CapsuleMesh).height = 0.54
	fore.rotation.x = 1.15
	arm_pivot.add_child(fore)

	for c_idx in range(-1, 2):
		var claw := _make_part(CylinderMesh.new(), _bone_mat, Vector3(side * 0.02 + float(c_idx) * 0.022, -0.52, 0.62))
		(claw.mesh as CylinderMesh).top_radius = 0.002
		(claw.mesh as CylinderMesh).bottom_radius = 0.012
		(claw.mesh as CylinderMesh).height = 0.14
		claw.rotation.x = 1.45
		arm_pivot.add_child(claw)

	return arm_pivot


func _make_part(mesh_res: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh_res
	m.material_override = mat
	m.position = pos
	return m
