class_name ShadowRig
extends Node3D
## Sombra articulada con esqueleto real (Skeleton_Rogue.glb) y movimientos espasmodicos.

const SHADOW_SCENE := preload("res://assets/models/skeletons/Skeleton_Rogue.glb")

var _skeleton: Skeleton3D
var _bone_indices: Dictionary = {}
var _bone_rest_rots: Dictionary = {}
var _time: float = 0.0


func _ready() -> void:
	var model := SHADOW_SCENE.instantiate() as Node3D
	if model:
		model.position = Vector3(0.0, -0.95, 0.0)
		model.scale = Vector3(0.95, 1.15, 0.95)
		add_child(model)
		_scan_and_darken(model)
		_cache_bones()
		_attach_eyes_to_head()


func _process(delta: float) -> void:
	_time += delta
	if _skeleton == null:
		return
	var twitch: float = 0.28 if fmod(_time, 2.1) < 0.11 else 0.0
	_apply_bone("head", Vector3(0.15 + sin(_time * 3.0) * 0.08, sin(_time * 1.9) * 0.12, sin(_time * 2.4) * 0.16 + twitch))
	_apply_bone("chest", Vector3(0.12 + sin(_time * 2.0) * 0.04, 0.0, sin(_time * 1.5) * 0.05))
	_apply_bone("upperarm.l", Vector3(-0.25 + sin(_time * 2.6) * 0.08, 0.0, 0.12))
	_apply_bone("upperarm.r", Vector3(-0.25 - sin(_time * 2.6) * 0.08, 0.0, -0.12))


func _scan_and_darken(node: Node) -> void:
	if node is Skeleton3D and _skeleton == null:
		_skeleton = node as Skeleton3D
	elif node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var dark_mat := StandardMaterial3D.new()
		dark_mat.albedo_color = Color(0.04, 0.04, 0.06)
		dark_mat.albedo_texture = load("res://assets/textures/shadow_bark/Diffuse.jpg") as Texture2D
		dark_mat.normal_enabled = true
		dark_mat.normal_texture = load("res://assets/textures/shadow_bark/nor_gl.jpg") as Texture2D
		dark_mat.roughness = 0.92
		dark_mat.uv1_triplanar = true
		dark_mat.emission_enabled = true
		dark_mat.emission = Color(0.06, 0.10, 0.22)
		dark_mat.emission_energy_multiplier = 0.35
		mi.material_override = dark_mat
	for child in node.get_children():
		_scan_and_darken(child)


func _cache_bones() -> void:
	if _skeleton == null:
		return
	for i in range(_skeleton.get_bone_count()):
		var bname: String = _skeleton.get_bone_name(i).to_lower()
		for t in ["chest", "head", "upperarm.l", "upperarm.r"]:
			if not _bone_indices.has(t) and bname.contains(t):
				_bone_indices[t] = i
				_bone_rest_rots[t] = _skeleton.get_bone_pose_rotation(i)


func _apply_bone(key: String, euler_rad: Vector3) -> void:
	if not _bone_indices.has(key):
		return
	var idx: int = _bone_indices[key]
	_skeleton.set_bone_pose_rotation(idx, _bone_rest_rots[key] * Quaternion.from_euler(euler_rad))


func _attach_eyes_to_head() -> void:
	if _skeleton == null or not _bone_indices.has("head"):
		return
	var attach := BoneAttachment3D.new()
	attach.bone_name = _skeleton.get_bone_name(_bone_indices["head"])
	_skeleton.add_child(attach)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.85, 0.92, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.65, 0.82, 1.0)
	eye_mat.emission_energy_multiplier = 4.5

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.025
		sp.height = 0.05
		eye.mesh = sp
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.075, 0.20, 0.15)
		attach.add_child(eye)
