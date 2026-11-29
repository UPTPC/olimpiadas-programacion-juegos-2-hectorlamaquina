class_name TableDiceManager
extends Node3D
## Gestiona los 3 dados fisicos 3D (RigidBody3D) sobre la mesa,
## sincronizados con las tiradas y etiquetas de GameState.

const DIE_SIZE := 0.085
const TABLE_TOP_Y := 0.83
const SETTLE_TIME := 0.55

var _dice_bodies: Array[RigidBody3D] = []
var _dice_meshes: Array[MeshInstance3D] = []
var _target_values: Array[int] = [1, 1, 1]
var _target_tags: Array[String] = ["BONE", "BONE", "BONE"]
var _anim_timers: Array[float] = [-1.0, -1.0, -1.0]
var _settling: Array[bool] = [false, false, false]


func _ready() -> void:
	_create_table_bounds()
	for i in range(3):
		_create_die(i)

	GameEvents.dice_rolled.connect(_on_dice_rolled)
	GameEvents.round_started.connect(_on_round_started)


func _physics_process(delta: float) -> void:
	for i in range(_dice_bodies.size()):
		if _anim_timers[i] < 0.0:
			continue

		_anim_timers[i] += delta
		var body: RigidBody3D = _dice_bodies[i]

		if not _settling[i] and _anim_timers[i] >= SETTLE_TIME:
			_settling[i] = true
			body.freeze = true
			var target_basis: Basis = _basis_for_top_value(_target_values[i])
			var target_pos := Vector3(
				clamp(body.position.x, -0.46, 0.46),
				TABLE_TOP_Y + DIE_SIZE * 0.5,
				clamp(body.position.z, -0.22, 0.28)
			)
			var tw := create_tween().set_parallel(true)
			tw.tween_property(body, "position", target_pos, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(body, "basis", target_basis, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_anim_timers[i] = -1.0


func _on_dice_rolled(results: Array) -> void:
	for i in range(min(results.size(), _dice_bodies.size())):
		var face: DiceFaceData = results[i]
		_target_values[i] = clamp(face.value, 1, 6)
		_target_tags[i] = face.tag
		_apply_tag_material(i, face.tag)
		_throw_die(i)


func _on_round_started(_seal: int, _target: int) -> void:
	for i in range(_dice_bodies.size()):
		_apply_tag_material(i, "BONE")
		_dice_bodies[i].freeze = true
		_dice_bodies[i].position = Vector3((i - 1) * 0.22, TABLE_TOP_Y + DIE_SIZE * 0.5, 0.08)
		_dice_bodies[i].basis = Basis.IDENTITY
		_anim_timers[i] = -1.0
		_settling[i] = false


func _throw_die(index: int) -> void:
	var body: RigidBody3D = _dice_bodies[index]
	body.freeze = false
	body.position = Vector3((index - 1) * 0.21 + randf_range(-0.04, 0.04), TABLE_TOP_Y + 0.34 + index * 0.04, 0.18)
	body.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	body.linear_velocity = Vector3(randf_range(-0.45, 0.45), -0.6, randf_range(-0.65, -0.25))
	body.angular_velocity = Vector3(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0), randf_range(-14.0, 14.0))
	_anim_timers[index] = 0.0
	_settling[index] = false


func _create_die(index: int) -> void:
	var body := RigidBody3D.new()
	body.name = "Die3D_%d" % index
	body.mass = 0.25
	body.freeze = true
	body.position = Vector3((index - 1) * 0.22, TABLE_TOP_Y + DIE_SIZE * 0.5, 0.08)

	var phys := PhysicsMaterial.new()
	phys.bounce = 0.32
	phys.friction = 0.78
	body.physics_material_override = phys

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * DIE_SIZE
	col.shape = shape
	body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * DIE_SIZE
	mesh_inst.mesh = box

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.81, 0.72)
	mat.roughness = 0.55
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	_add_pips_to_die(mesh_inst)

	add_child(body)
	_dice_bodies.append(body)
	_dice_meshes.append(mesh_inst)


func _apply_tag_material(index: int, tag: String) -> void:
	var mat := _dice_meshes[index].material_override as StandardMaterial3D
	if mat == null:
		return
	match tag:
		"ECHO":
			mat.albedo_color = Color(0.32, 0.78, 0.88)
			mat.emission_enabled = true
			mat.emission = Color(0.12, 0.55, 0.72)
			mat.emission_energy_multiplier = 0.8
		"BLOOD":
			mat.albedo_color = Color(0.76, 0.16, 0.18)
			mat.emission_enabled = true
			mat.emission = Color(0.65, 0.08, 0.1)
			mat.emission_energy_multiplier = 0.75
		"CURSED":
			mat.albedo_color = Color(0.56, 0.24, 0.76)
			mat.emission_enabled = true
			mat.emission = Color(0.45, 0.12, 0.65)
			mat.emission_energy_multiplier = 0.75
		"GOLD":
			mat.albedo_color = Color(0.92, 0.76, 0.22)
			mat.emission_enabled = true
			mat.emission = Color(0.82, 0.62, 0.12)
			mat.emission_energy_multiplier = 0.65
		_:
			mat.albedo_color = Color(0.86, 0.81, 0.72)
			mat.emission_enabled = false


func _add_pips_to_die(parent_mesh: MeshInstance3D) -> void:
	var pip_mesh := SphereMesh.new()
	pip_mesh.radius = 0.0065
	pip_mesh.height = 0.013

	var pip_mat := StandardMaterial3D.new()
	pip_mat.albedo_color = Color(0.08, 0.06, 0.06)
	pip_mat.roughness = 0.35

	var h: float = DIE_SIZE * 0.5
	var o: float = DIE_SIZE * 0.24

	# +Y = 1, -Y = 6, +Z = 2, -Z = 5, +X = 3, -X = 4
	var face_pips: Dictionary = {
		1: [Vector3(0, h, 0)],
		6: [Vector3(-o, -h, -o), Vector3(o, -h, -o), Vector3(-o, -h, 0), Vector3(o, -h, 0), Vector3(-o, -h, o), Vector3(o, -h, o)],
		2: [Vector3(-o, o, h), Vector3(o, -o, h)],
		5: [Vector3(-o, o, -h), Vector3(o, o, -h), Vector3(0, 0, -h), Vector3(-o, -o, -h), Vector3(o, -o, -h)],
		3: [Vector3(h, o, -o), Vector3(h, 0, 0), Vector3(h, -o, o)],
		4: [Vector3(-h, o, -o), Vector3(-h, o, o), Vector3(-h, -o, -o), Vector3(-h, -o, o)],
	}

	for val in face_pips:
		for pos in face_pips[val]:
			var pip := MeshInstance3D.new()
			pip.mesh = pip_mesh
			pip.material_override = pip_mat
			pip.position = pos
			parent_mesh.add_child(pip)


func _basis_for_top_value(val: int) -> Basis:
	var yaw: float = randf_range(-0.35, 0.35)
	var b := Basis.IDENTITY
	match val:
		1:
			b = Basis.IDENTITY
		2:
			b = Basis(Vector3.RIGHT, -PI * 0.5)
		3:
			b = Basis(Vector3.FORWARD, PI * 0.5)
		4:
			b = Basis(Vector3.FORWARD, -PI * 0.5)
		5:
			b = Basis(Vector3.RIGHT, PI * 0.5)
		6:
			b = Basis(Vector3.RIGHT, PI)
	return Basis(Vector3.UP, yaw) * b


func _create_table_bounds() -> void:
	var bounds := StaticBody3D.new()
	bounds.name = "DiceBounds"
	add_child(bounds)

	var walls: Array[Array] = [
		[Vector3(0, TABLE_TOP_Y + 0.15, -0.32), Vector3(1.15, 0.4, 0.06)],
		[Vector3(0, TABLE_TOP_Y + 0.15, 0.36), Vector3(1.15, 0.4, 0.06)],
		[Vector3(-0.56, TABLE_TOP_Y + 0.15, 0.02), Vector3(0.06, 0.4, 0.72)],
		[Vector3(0.56, TABLE_TOP_Y + 0.15, 0.02), Vector3(0.06, 0.4, 0.72)],
	]
	for w in walls:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = w[1]
		cs.shape = box
		cs.position = w[0]
		bounds.add_child(cs)
