class_name EntityRig
extends Node3D
## Entidad con esqueleto real (Skeleton_Mage.glb) animado mediante Skeleton3D
## y evolucion visual a lo largo de los 5 Sellos.

const ENTITY_SCENE := preload("res://assets/models/skeletons/Skeleton_Mage.glb")

var _model_root: Node3D
var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer
var _meshes: Array[MeshInstance3D] = []
var _eye_mat: StandardMaterial3D
var _bone_rest_rots: Dictionary = {}
var _bone_indices: Dictionary = {}

var _time: float = 0.0
var _current_seal: int = 1


func _ready() -> void:
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(1.0, 0.16, 0.14)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(1.0, 0.06, 0.06)
	_eye_mat.emission_energy_multiplier = 4.0

	_model_root = ENTITY_SCENE.instantiate() as Node3D
	if _model_root:
		_model_root.position = Vector3(0.0, -0.82, 0.0)
		_model_root.scale = Vector3.ONE * 0.92
		add_child(_model_root)
		_scan_nodes(_model_root)
		_cache_bones()
		_attach_eyes_to_head()

	if _anim_player:
		var anims := _anim_player.get_animation_list()
		if anims.size() > 0:
			var pick: String = anims[0]
			for a in anims:
				if String(a).to_lower().contains("idle"):
					pick = a
					break
			_anim_player.play(pick)

	GameEvents.round_started.connect(_on_round_started)
	set_evolution(GameState.seal_level)


func _process(delta: float) -> void:
	_time += delta
	if _skeleton == null:
		return

	var c: float = float(_current_seal - 1) / 4.0

	# Respiracion y balanceo del torso/pecho
	_apply_bone_offset("chest", Vector3(sin(_time * 1.4) * 0.04 + c * 0.12, 0.0, sin(_time * 0.7) * 0.03))
	_apply_bone_offset("spine", Vector3(0.05 + c * 0.1, sin(_time * 0.5) * 0.04, 0.0))

	# Cabeza inclinada y espasmos sutiles
	var tilt: float = 0.0 if _current_seal < 2 else (0.16 + c * 0.16)
	var twitch: float = 0.12 if (_current_seal >= 3 and fmod(_time, 4.2) < 0.1) else 0.0
	_apply_bone_offset("head", Vector3(sin(_time * 1.1) * 0.05, sin(_time * 0.6) * 0.08, tilt + twitch))

	# Brazos alzandose y extendiendose hacia la mesa segun el Sello
	var arm_reach: float = -0.35 - c * 0.65
	_apply_bone_offset("upperarm.l", Vector3(arm_reach + sin(_time * 1.3) * 0.05, 0.0, 0.15))
	_apply_bone_offset("upperarm.r", Vector3(arm_reach - sin(_time * 1.3) * 0.05, 0.0, -0.15))
	_apply_bone_offset("forearm.l", Vector3(-0.35 - c * 0.3, 0.0, 0.0))
	_apply_bone_offset("forearm.r", Vector3(-0.35 - c * 0.3, 0.0, 0.0))


func _on_round_started(seal_level: int, _target: int) -> void:
	set_evolution(seal_level)


func set_evolution(seal_level: int) -> void:
	_current_seal = clamp(seal_level, 1, 5)
	var c: float = float(_current_seal - 1) / 4.0

	if _eye_mat:
		_eye_mat.emission_energy_multiplier = 4.0 + c * 5.0

	for mi in _meshes:
		for s in range(mi.get_surface_override_material_count()):
			var mat := mi.get_active_material(s) as StandardMaterial3D
			if mat:
				mat.albedo_color = Color(0.32 - c * 0.14, 0.24 - c * 0.16, 0.28 - c * 0.18)
				mat.roughness = 0.78
				mat.emission_enabled = _current_seal >= 3
				mat.emission = Color(0.55, 0.03, 0.04)
				mat.emission_energy_multiplier = c * 0.5


func _scan_nodes(node: Node) -> void:
	if node is Skeleton3D and _skeleton == null:
		_skeleton = node as Skeleton3D
	elif node is AnimationPlayer and _anim_player == null:
		_anim_player = node as AnimationPlayer
	elif node is MeshInstance3D:
		var mi := node as MeshInstance3D
		for s in range(mi.mesh.get_surface_count() if mi.mesh else 0):
			var orig := mi.get_active_material(s)
			if orig is StandardMaterial3D:
				mi.set_surface_override_material(s, orig.duplicate())
		_meshes.append(mi)
	for child in node.get_children():
		_scan_nodes(child)


func _cache_bones() -> void:
	if _skeleton == null:
		return
	var targets := ["spine", "chest", "head", "upperarm.l", "upperarm.r", "forearm.l", "forearm.r"]
	for i in range(_skeleton.get_bone_count()):
		var bname: String = _skeleton.get_bone_name(i).to_lower()
		for t in targets:
			if not _bone_indices.has(t) and bname.contains(t):
				_bone_indices[t] = i
				_bone_rest_rots[t] = _skeleton.get_bone_pose_rotation(i)


func _apply_bone_offset(key: String, euler_rad: Vector3) -> void:
	if not _bone_indices.has(key):
		return
	var idx: int = _bone_indices[key]
	var base_q: Quaternion = _bone_rest_rots[key]
	var delta_q := Quaternion.from_euler(euler_rad)
	_skeleton.set_bone_pose_rotation(idx, base_q * delta_q)


func _attach_eyes_to_head() -> void:
	if _skeleton == null or not _bone_indices.has("head"):
		return
	var head_idx: int = _bone_indices["head"]
	var attach := BoneAttachment3D.new()
	attach.bone_name = _skeleton.get_bone_name(head_idx)
	_skeleton.add_child(attach)

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.032
		sp.height = 0.064
		eye.mesh = sp
		eye.material_override = _eye_mat
		eye.position = Vector3(side * 0.085, 0.22, 0.16)
		attach.add_child(eye)
