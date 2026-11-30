class_name ShadowRig
extends Node3D
## Sombra alta y demacrada con Skeleton3D real, BoneAttachment3D y AnimationPlayer.

var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.035, 0.035, 0.048)
	mat.albedo_texture = load("res://assets/textures/shadow_bark/Diffuse.jpg") as Texture2D
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/shadow_bark/nor_gl.jpg") as Texture2D
	mat.normal_scale = 1.7
	mat.roughness = 0.94
	mat.uv1_triplanar = true
	mat.emission_enabled = true
	mat.emission = Color(0.06, 0.10, 0.22)
	mat.emission_energy_multiplier = 0.35

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.85, 0.92, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(0.65, 0.82, 1.0)
	eye_mat.emission_energy_multiplier = 4.5

	_skeleton = Skeleton3D.new()
	_skeleton.name = "Skeleton3D"
	_skeleton.position = Vector3(0.0, -0.98, 0.0)
	add_child(_skeleton)

	var hips := _add_bone("hips", -1, Vector3(0, 0.95, 0))
	var spine := _add_bone("spine", hips, Vector3(0, 0.32, 0.02))
	var chest := _add_bone("chest", spine, Vector3(0, 0.34, 0.03))
	var head := _add_bone("head", chest, Vector3(0, 0.32, 0.06))
	var leg_l := _add_bone("leg_l", hips, Vector3(-0.09, 0.0, 0))
	var leg_r := _add_bone("leg_r", hips, Vector3(0.09, 0.0, 0))
	var arm_l := _add_bone("arm_l", chest, Vector3(-0.18, 0.20, 0.02))
	var arm_r := _add_bone("arm_r", chest, Vector3(0.18, 0.20, 0.02))

	_attach("spine").add_child(_cyl(mat, 0.09, 0.12, 0.42, Vector3(0, 0.16, 0)))
	_attach("chest").add_child(_cyl(mat, 0.14, 0.09, 0.38, Vector3(0, 0.15, 0)))
	_attach( "leg_l").add_child(_cyl(mat, 0.04, 0.022, 0.96, Vector3(0, -0.48, 0)))
	_attach("leg_r").add_child(_cyl(mat, 0.04, 0.022, 0.96, Vector3(0, -0.48, 0)))
	_attach("arm_l").add_child(_cyl(mat, 0.03, 0.014, 0.92, Vector3(0, -0.46, 0)))
	_attach("arm_r").add_child(_cyl(mat, 0.03, 0.014, 0.92, Vector3(0, -0.46, 0)))

	var a_head := _attach("head")
	var skull := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.105
	sm.height = 0.26
	skull.mesh = sm
	skull.material_override = mat
	skull.scale = Vector3(0.74, 1.2, 0.95)
	skull.position = Vector3(0, 0.1, 0)
	a_head.add_child(skull)

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.007
		es.height = 0.014
		eye.mesh = es
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.04, 0.11, 0.095)
		a_head.add_child(eye)

	_anim_player = AnimationPlayer.new()
	_anim_player.name = "AnimationPlayer"
	add_child(_anim_player)

	var lib := AnimationLibrary.new()
	var stalk := Animation.new()
	stalk.length = 2.4
	stalk.loop_mode = Animation.LOOP_LINEAR
	_add_rot_track(stalk, "Skeleton3D:head", [
		[0.0, Vector3(0.18, 0.0, 0.15)],
		[0.9, Vector3(0.22, 0.14, -0.22)],
		[1.1, Vector3(-0.10, -0.18, 0.34)],
		[2.4, Vector3(0.18, 0.0, 0.15)],
	])
	_add_rot_track(stalk, "Skeleton3D:arm_l", [
		[0.0, Vector3(-0.2, 0, 0.08)],
		[1.2, Vector3(-0.45, 0, 0.12)],
		[2.4, Vector3(-0.2, 0, 0.08)],
	])
	_add_rot_track(stalk, "Skeleton3D:arm_r", [
		[0.0, Vector3(-0.2, 0, -0.08)],
		[1.2, Vector3(-0.45, 0, -0.12)],
		[2.4, Vector3(-0.2, 0, -0.08)],
	])
	lib.add_animation("stalk", stalk)
	_anim_player.add_animation_library("", lib)
	_anim_player.play("stalk")


func _add_rot_track(anim: Animation, path: String, keys: Array) -> void:
	var tid: int = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(tid, path)
	for k in keys:
		anim.rotation_track_insert_key(tid, float(k[0]), Quaternion.from_euler(k[1]))


func _add_bone(bname: String, parent_idx: int, rest_pos: Vector3) -> int:
	var idx: int = _skeleton.get_bone_count()
	_skeleton.add_bone(bname)
	if parent_idx >= 0:
		_skeleton.set_bone_parent(idx, parent_idx)
	_skeleton.set_bone_rest(idx, Transform3D(Basis.IDENTITY, rest_pos))
	_skeleton.reset_bone_pose(idx)
	return idx


func _attach(bname: String) -> BoneAttachment3D:
	var att := BoneAttachment3D.new()
	att.bone_name = bname
	_skeleton.add_child(att)
	return att


func _cyl(mat: Material, tr: float, br: float, h: float, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = tr
	c.bottom_radius = br
	c.height = h
	m.mesh = c
	m.material_override = mat
	m.position = pos
	return m
