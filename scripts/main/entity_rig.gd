class_name EntityRig
extends Node3D
## Integra el modelo 3D CC0 'gothic_statue' de Poly Haven como cuerpo principal
## de La Entidad y lo evoluciona visualmente a lo largo de los 5 Sellos.

const STATUE_SCENE := preload("res://assets/models/gothic_statue/gothic_statue_1k.gltf")
const VOID_SHADER := preload("res://shaders/entity_void.gdshader")

var _statue_root: Node3D
var _statue_meshes: Array[MeshInstance3D] = []
var _void_mat: ShaderMaterial
var _bone_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D

var _left_arm: Node3D
var _right_arm: Node3D
var _horns_group: Node3D
var _extra_eyes_group: Node3D
var _eyes_pivot: Node3D
var _time: float = 0.0
var _current_seal: int = 1


func _ready() -> void:
	_setup_materials()
	_build_statue_body()
	_build_evolutions()
	GameEvents.round_started.connect(_on_round_started)
	set_evolution(GameState.seal_level)


func _process(delta: float) -> void:
	_time += delta
	var c: float = float(_current_seal - 1) / 4.0
	if _statue_root:
		var sway: float = sin(_time * (0.8 + c * 0.6)) * (0.02 + c * 0.03)
		_statue_root.rotation.z = sway
	if _eyes_pivot:
		_eyes_pivot.rotation.z = sin(_time * 1.1) * 0.03
	if _left_arm and _right_arm:
		var reach: float = -0.1 - c * 0.45
		_left_arm.rotation.x = reach + sin(_time * 1.3) * 0.04
		_right_arm.rotation.x = reach - sin(_time * 1.3) * 0.04


func _on_round_started(seal_level: int, _target: int) -> void:
	set_evolution(seal_level)


func set_evolution(seal_level: int) -> void:
	_current_seal = clamp(seal_level, 1, 5)
	var c: float = float(_current_seal - 1) / 4.0

	if _void_mat:
		_void_mat.set_shader_parameter("corruption", 0.15 + c * 0.85)
	if _eye_mat:
		_eye_mat.emission_energy_multiplier = 3.5 + c * 4.5

	for m in _statue_meshes:
		var mat := m.get_active_material(0) as StandardMaterial3D
		if mat:
			mat.albedo_color = Color(0.55 - c * 0.25, 0.50 - c * 0.34, 0.52 - c * 0.34)
			mat.emission_enabled = _current_seal >= 3
			mat.emission = Color(0.55, 0.04, 0.05)
			mat.emission_energy_multiplier = c * 0.45

	if _horns_group:
		_horns_group.visible = _current_seal >= 2
		_horns_group.scale = Vector3.ONE * (0.7 + c * 0.5)
	if _left_arm and _right_arm:
		_left_arm.visible = _current_seal >= 2
		_right_arm.visible = _current_seal >= 2
	if _extra_eyes_group:
		_extra_eyes_group.visible = _current_seal >= 4


func _setup_materials() -> void:
	_void_mat = ShaderMaterial.new()
	_void_mat.shader = VOID_SHADER
	_void_mat.set_shader_parameter("corruption", 0.15)

	_bone_mat = StandardMaterial3D.new()
	_bone_mat.albedo_color = Color(0.58, 0.52, 0.44)
	_bone_mat.roughness = 0.72

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(1.0, 0.18, 0.16)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(1.0, 0.08, 0.08)
	_eye_mat.emission_energy_multiplier = 3.5


func _build_statue_body() -> void:
	_statue_root = STATUE_SCENE.instantiate() as Node3D
	if _statue_root == null:
		return
	add_child(_statue_root)

	_collect_meshes(_statue_root)
	# Normalizar altura y centrar frente a la mesa
	var aabb := AABB()
	var first: bool = true
	for m in _statue_meshes:
		var maabb: AABB = m.get_aabb()
		if first:
			aabb = maabb
			first = false
		else:
			aabb = aabb.merge(maabb)

	var h: float = max(0.01, aabb.size.y)
	var target_height: float = 1.68
	var s: float = target_height / h
	_statue_root.scale = Vector3.ONE * s
	var center_xz := Vector2(aabb.position.x + aabb.size.x * 0.5, aabb.position.z + aabb.size.z * 0.5)
	_statue_root.position = Vector3(-center_xz.x * s, -0.78 - aabb.position.y * s, -center_xz.y * s)


func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var orig := mi.get_active_material(0)
		if orig is StandardMaterial3D:
			var dup := orig.duplicate() as StandardMaterial3D
			mi.set_surface_override_material(0, dup)
		_statue_meshes.append(mi)
	for child in node.get_children():
		_collect_meshes(child)


func _build_evolutions() -> void:
	# Ojos emisivos bajo el velo de la estatua
	_eyes_pivot = Node3D.new()
	_eyes_pivot.position = Vector3(0, 0.62, 0.14)
	add_child(_eyes_pivot)
	for side in [-1.0, 1.0]:
		var pupil := _make_part(SphereMesh.new(), _eye_mat, Vector3(side * 0.055, 0.0, 0.04))
		(pupil.mesh as SphereMesh).radius = 0.012
		(pupil.mesh as SphereMesh).height = 0.024
		_eyes_pivot.add_child(pupil)

	# Cuernos oseos emergentes (Sello 2+)
	_horns_group = Node3D.new()
	_horns_group.position = Vector3(0, 0.78, 0.02)
	_horns_group.visible = false
	add_child(_horns_group)
	for side in [-1.0, 1.0]:
		var horn := _make_part(CylinderMesh.new(), _bone_mat, Vector3(side * 0.13, 0.18, -0.02))
		(horn.mesh as CylinderMesh).top_radius = 0.005
		(horn.mesh as CylinderMesh).bottom_radius = 0.032
		(horn.mesh as CylinderMesh).height = 0.36
		horn.rotation = Vector3(-0.25, 0.0, -side * 0.45)
		_horns_group.add_child(horn)

	# Ojos adicionales en frente y pecho (Sello 4+)
	_extra_eyes_group = Node3D.new()
	_extra_eyes_group.visible = false
	add_child(_extra_eyes_group)
	for pos in [Vector3(0, 0.74, 0.18), Vector3(-0.08, 0.25, 0.20), Vector3(0.08, 0.25, 0.20)]:
		var ex := _make_part(SphereMesh.new(), _eye_mat, pos)
		(ex.mesh as SphereMesh).radius = 0.013
		(ex.mesh as SphereMesh).height = 0.026
		_extra_eyes_group.add_child(ex)

	# Brazos largos oscuros con garras hacia la mesa (Sello 2+)
	_left_arm = _build_arm(-1.0)
	_right_arm = _build_arm(1.0)
	add_child(_left_arm)
	add_child(_right_arm)


func _build_arm(side: float) -> Node3D:
	var arm_pivot := Node3D.new()
	arm_pivot.position = Vector3(side * 0.32, 0.32, 0.04)

	var upper := _make_part(CapsuleMesh.new(), _void_mat, Vector3(side * 0.04, -0.24, 0.08))
	(upper.mesh as CapsuleMesh).radius = 0.055
	(upper.mesh as CapsuleMesh).height = 0.52
	upper.rotation.x = 0.35
	arm_pivot.add_child(upper)

	var fore := _make_part(CapsuleMesh.new(), _void_mat, Vector3(side * 0.02, -0.44, 0.34))
	(fore.mesh as CapsuleMesh).radius = 0.042
	(fore.mesh as CapsuleMesh).height = 0.52
	fore.rotation.x = 1.15
	arm_pivot.add_child(fore)

	for c_idx in range(-1, 2):
		var claw := _make_part(CylinderMesh.new(), _bone_mat, Vector3(side * 0.02 + float(c_idx) * 0.022, -0.52, 0.62))
		(claw.mesh as CylinderMesh).top_radius = 0.002
		(claw.mesh as CylinderMesh).bottom_radius = 0.011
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
