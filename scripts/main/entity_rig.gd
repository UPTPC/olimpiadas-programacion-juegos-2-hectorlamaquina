class_name EntityRig
extends Node3D
## Entidad de terror con proporciones altas y demacradas, Skeleton3D real,
## BoneAttachment3D y AnimationPlayer con animaciones editables por hueso.

const VOID_SHADER := preload("res://shaders/entity_void.gdshader")

var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer
var _void_mat: ShaderMaterial
var _skin_mat: StandardMaterial3D
var _bone_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D

var _horns_group: Node3D
var _extra_eyes_group: Node3D
var _head_attach: BoneAttachment3D
var _current_seal: int = 1
var _talk_timer: float = 0.0
var _twitch_timer: float = 4.5
var _jaw_idx: int = -1


func _ready() -> void:
	_setup_materials()
	_build_skeleton_and_meshes()
	_build_animations()

	GameEvents.round_started.connect(_on_round_started)
	GameEvents.dialogue_requested.connect(_on_dialogue_requested)
	set_evolution(GameState.seal_level)
	if _anim_player:
		_anim_player.play("idle")


func _process(delta: float) -> void:
	if _jaw_idx >= 0 and _skeleton:
		if _talk_timer > 0.0:
			_talk_timer -= delta
			var open_amt: float = 0.14 + abs(sin(_talk_timer * 18.0)) * 0.24
			_skeleton.set_bone_pose_rotation(_jaw_idx, Quaternion.from_euler(Vector3(open_amt, 0, 0)))
		else:
			var base_jaw: float = 0.04 if _current_seal < 2 else (0.12 + float(_current_seal - 1) * 0.05)
			_skeleton.set_bone_pose_rotation(_jaw_idx, Quaternion.from_euler(Vector3(base_jaw, 0, 0)))

	_twitch_timer -= delta
	if _twitch_timer <= 0.0:
		_twitch_timer = randf_range(3.5, 7.5)
		if _anim_player and _anim_player.has_animation("twitch") and _current_seal >= 2:
			_anim_player.play("twitch")
			_anim_player.queue("idle")


func _on_round_started(seal_level: int, _target: int) -> void:
	set_evolution(seal_level)
	if _anim_player and _anim_player.has_animation("lean_in"):
		_anim_player.play("lean_in")
		_anim_player.queue("idle")


func _on_dialogue_requested(_speaker: String, text: String, is_entity: bool) -> void:
	if is_entity:
		_talk_timer = clamp(float(text.length()) * 0.032, 0.8, 3.2)


func trigger_jumpscare() -> void:
	_talk_timer = 1.4
	if _anim_player and _anim_player.has_animation("jumpscare"):
		_anim_player.play("jumpscare")


func get_face_global_position() -> Vector3:
	if _head_attach:
		return _head_attach.global_position + Vector3(0.0, 0.07, 0.0)
	return global_position + Vector3(0.0, 0.68, 0.0)


func set_evolution(seal_level: int) -> void:
	_current_seal = clamp(seal_level, 1, 5)
	var c: float = float(_current_seal - 1) / 4.0
	if _void_mat:
		_void_mat.set_shader_parameter("corruption", 0.12 + c * 0.88)
	if _eye_mat:
		_eye_mat.emission_energy_multiplier = 4.0 + c * 5.0
	if _horns_group:
		_horns_group.visible = _current_seal >= 3
		_horns_group.scale = Vector3.ONE * (0.75 + c * 0.45)
	if _extra_eyes_group:
		_extra_eyes_group.visible = _current_seal >= 4


func _setup_materials() -> void:
	_void_mat = ShaderMaterial.new()
	_void_mat.shader = VOID_SHADER
	_void_mat.set_shader_parameter("corruption", 0.12)

	_skin_mat = StandardMaterial3D.new()
	_skin_mat.albedo_color = Color(0.06, 0.055, 0.06)
	_skin_mat.albedo_texture = load("res://assets/textures/shadow_bark/Diffuse.jpg") as Texture2D
	_skin_mat.normal_enabled = true
	_skin_mat.normal_texture = load("res://assets/textures/shadow_bark/nor_gl.jpg") as Texture2D
	_skin_mat.normal_scale = 1.6
	_skin_mat.roughness_texture = load("res://assets/textures/shadow_bark/Rough.jpg") as Texture2D
	_skin_mat.roughness = 0.92
	_skin_mat.uv1_triplanar = true

	_bone_mat = StandardMaterial3D.new()
	_bone_mat.albedo_color = Color(0.46, 0.40, 0.34)
	_bone_mat.roughness = 0.72

	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(1.0, 0.12, 0.12)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(1.0, 0.04, 0.04)
	_eye_mat.emission_energy_multiplier = 4.0


func _build_skeleton_and_meshes() -> void:
	_skeleton = Skeleton3D.new()
	_skeleton.name = "Skeleton3D"
	_skeleton.position = Vector3(0.0, -0.78, 0.0)
	add_child(_skeleton)

	# Jerarquia real de huesos con proporciones humanas alargadas y demacradas
	var hips := _add_bone("hips", -1, Vector3(0, 0.52, 0))
	var spine := _add_bone("spine", hips, Vector3(0, 0.24, 0.02))
	var chest := _add_bone("chest", spine, Vector3(0, 0.28, 0.03))
	var neck := _add_bone("neck", chest, Vector3(0, 0.26, 0.03))
	var head := _add_bone("head", neck, Vector3(0, 0.18, 0.04))
	_jaw_idx = _add_bone("jaw", head, Vector3(0, -0.02, 0.02))

	var uarm_l := _add_bone("upperarm_l", chest, Vector3(-0.22, 0.18, 0.02))
	var farm_l := _add_bone("forearm_l", uarm_l, Vector3(-0.04, -0.34, 0.08))
	var hand_l := _add_bone("hand_l", farm_l, Vector3(0.0, -0.32, 0.12))

	var uarm_r := _add_bone("upperarm_r", chest, Vector3(0.22, 0.18, 0.02))
	var farm_r := _add_bone("forearm_r", uarm_r, Vector3(0.04, -0.34, 0.08))
	var hand_r := _add_bone("hand_r", farm_r, Vector3(0.0, -0.32, 0.12))

	# Mallas enlazadas por BoneAttachment3D
	var a_spine := _attach("spine")
	a_spine.add_child(_make_capsule(_void_mat, 0.16, 0.42, Vector3(0, 0.12, 0), Vector3(1.1, 1.0, 0.68)))

	var a_chest := _attach("chest")
	a_chest.add_child(_make_capsule(_skin_mat, 0.19, 0.38, Vector3(0, 0.12, 0), Vector3(1.2, 1.0, 0.65)))
	for i in range(4):
		for side in [-1.0, 1.0]:
			var rib := _make_capsule(_bone_mat, 0.012, 0.20, Vector3(side * 0.11, 0.18 - float(i) * 0.07, 0.11), Vector3.ONE)
			rib.rotation = Vector3(0.3, 0.0, side * 1.15)
			a_chest.add_child(rib)

	_extra_eyes_group = Node3D.new()
	_extra_eyes_group.visible = false
	a_chest.add_child(_extra_eyes_group)
	for pos in [Vector3(-0.08, 0.14, 0.14), Vector3(0.08, 0.14, 0.14)]:
		_extra_eyes_group.add_child(_make_sphere(_eye_mat, 0.009, pos))

	var a_neck := _attach("neck")
	a_neck.add_child(_make_cyl(_skin_mat, 0.055, 0.085, 0.24, Vector3(0, 0.09, 0.01)))

	var a_head := _attach("head")
	_head_attach = a_head
	var cranium := _make_sphere(_skin_mat, 0.115, Vector3(0, 0.08, 0.02))
	cranium.scale = Vector3(0.76, 1.18, 0.98)
	a_head.add_child(cranium)

	var socket_mat := StandardMaterial3D.new()
	socket_mat.albedo_color = Color(0.0, 0.0, 0.0)
	socket_mat.roughness = 1.0
	for side in [-1.0, 1.0]:
		var sock := _make_sphere(socket_mat, 0.026, Vector3(side * 0.044, 0.075, 0.105))
		sock.scale = Vector3(1.0, 0.82, 0.7)
		a_head.add_child(sock)
		a_head.add_child(_make_sphere(_eye_mat, 0.006, Vector3(side * 0.044, 0.075, 0.122)))

	_horns_group = Node3D.new()
	_horns_group.visible = false
	a_head.add_child(_horns_group)
	for side in [-1.0, 1.0]:
		var horn := _make_cyl(_bone_mat, 0.004, 0.024, 0.28, Vector3(side * 0.075, 0.24, -0.01))
		horn.rotation = Vector3(-0.22, 0.0, -side * 0.42)
		_horns_group.add_child(horn)

	var a_jaw := _attach("jaw")
	var jaw_box := MeshInstance3D.new()
	var jb := BoxMesh.new()
	jb.size = Vector3(0.095, 0.09, 0.12)
	jaw_box.mesh = jb
	jaw_box.material_override = _skin_mat
	jaw_box.position = Vector3(0, -0.045, 0.05)
	a_jaw.add_child(jaw_box)
	for t_x in [-0.03, -0.01, 0.01, 0.03]:
		a_jaw.add_child(_make_cyl(_bone_mat, 0.003, 0.006, 0.022, Vector3(t_x, 0.005, 0.105)))

	# Brazos largos y manos con garras
	for pair in [["upperarm_l", "forearm_l", "hand_l", -1.0], ["upperarm_r", "forearm_r", "hand_r", 1.0]]:
		var au := _attach(pair[0])
		au.add_child(_make_capsule(_skin_mat, 0.042, 0.36, Vector3(0, -0.17, 0.02), Vector3.ONE))
		var af := _attach(pair[1])
		af.add_child(_make_capsule(_skin_mat, 0.034, 0.35, Vector3(0, -0.16, 0.04), Vector3.ONE))
		var ah := _attach(pair[2])
		for c_idx in range(-1, 2):
			var claw := _make_cyl(_bone_mat, 0.002, 0.009, 0.14, Vector3(float(c_idx) * 0.018, -0.06, 0.05))
			claw.rotation.x = 0.65
			ah.add_child(claw)


func _build_animations() -> void:
	_anim_player = AnimationPlayer.new()
	_anim_player.name = "AnimationPlayer"
	add_child(_anim_player)

	var lib := AnimationLibrary.new()

	# Animacion IDLE (respiracion lenta, brazos hacia la mesa, leve inclinacion)
	var idle := Animation.new()
	idle.length = 3.2
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_rot_track(idle, "Skeleton3D:chest", [
		[0.0, Vector3(0.08, 0.0, 0.0)],
		[1.6, Vector3(0.14, 0.02, 0.02)],
		[3.2, Vector3(0.08, 0.0, 0.0)],
	])
	_add_rot_track(idle, "Skeleton3D:head", [
		[0.0, Vector3(0.05, -0.04, 0.06)],
		[1.6, Vector3(0.09, 0.05, -0.05)],
		[3.2, Vector3(0.05, -0.04, 0.06)],
	])
	_add_rot_track(idle, "Skeleton3D:upperarm_l", [
		[0.0, Vector3(-0.55, 0.0, 0.12)],
		[1.6, Vector3(-0.62, 0.0, 0.14)],
		[3.2, Vector3(-0.55, 0.0, 0.12)],
	])
	_add_rot_track(idle, "Skeleton3D:upperarm_r", [
		[0.0, Vector3(-0.55, 0.0, -0.12)],
		[1.6, Vector3(-0.62, 0.0, -0.14)],
		[3.2, Vector3(-0.55, 0.0, -0.12)],
	])
	_add_rot_track(idle, "Skeleton3D:forearm_l", [[0.0, Vector3(-0.65, 0, 0)], [3.2, Vector3(-0.65, 0, 0)]])
	_add_rot_track(idle, "Skeleton3D:forearm_r", [[0.0, Vector3(-0.65, 0, 0)], [3.2, Vector3(-0.65, 0, 0)]])
	lib.add_animation("idle", idle)

	# Animacion TWITCH (espasmo brusco de cuello y cabeza)
	var twitch := Animation.new()
	twitch.length = 0.55
	_add_rot_track(twitch, "Skeleton3D:head", [
		[0.0, Vector3(0.05, 0.0, 0.0)],
		[0.10, Vector3(-0.18, 0.24, 0.42)],
		[0.24, Vector3(0.12, -0.18, -0.32)],
		[0.55, Vector3(0.05, 0.0, 0.0)],
	])
	lib.add_animation("twitch", twitch)

	# Animacion LEAN_IN (se inclina hacia adelante al avanzar Sello)
	var lean := Animation.new()
	lean.length = 1.1
	_add_rot_track(lean, "Skeleton3D:spine", [
		[0.0, Vector3(0.0, 0, 0)],
		[0.45, Vector3(0.28, 0, 0)],
		[1.1, Vector3(0.08, 0, 0)],
	])
	_add_rot_track(lean, "Skeleton3D:upperarm_l", [
		[0.0, Vector3(-0.55, 0, 0.12)],
		[0.45, Vector3(-1.05, 0, 0.18)],
		[1.1, Vector3(-0.55, 0, 0.12)],
	])
	_add_rot_track(lean, "Skeleton3D:upperarm_r", [
		[0.0, Vector3(-0.55, 0, -0.12)],
		[0.45, Vector3(-1.05, 0, -0.18)],
		[1.1, Vector3(-0.55, 0, -0.12)],
	])
	lib.add_animation("lean_in", lean)

	# Animacion JUMPSCARE (abre brazos, agarra al jugador por los hombros y sacude la cabeza)
	var js := Animation.new()
	js.length = 1.45
	_add_rot_track(js, "Skeleton3D:spine", [
		[0.0, Vector3(0.0, 0, 0)],
		[0.16, Vector3(0.32, 0, 0)],
		[0.45, Vector3(0.18, 0, 0)],
		[1.45, Vector3(0.25, 0, 0)],
	])
	_add_rot_track(js, "Skeleton3D:head", [
		[0.0, Vector3(0.05, 0, 0)],
		[0.18, Vector3(-0.08, 0.0, -0.14)],
		[0.42, Vector3(0.06, 0.22, 0.24)],
		[0.68, Vector3(-0.08, -0.22, -0.24)],
		[0.95, Vector3(0.08, 0.18, 0.20)],
		[1.45, Vector3(0.0, 0.0, 0.0)],
	])
	_add_rot_track(js, "Skeleton3D:upperarm_l", [
		[0.0, Vector3(-0.55, 0, 0.12)],
		[0.16, Vector3(-1.45, 0.0, -0.45)],
		[0.36, Vector3(-1.55, 0.45, 0.35)],
		[0.85, Vector3(-1.50, 0.50, 0.40)],
		[1.45, Vector3(-1.45, 0.45, 0.35)],
	])
	_add_rot_track(js, "Skeleton3D:upperarm_r", [
		[0.0, Vector3(-0.55, 0, -0.12)],
		[0.16, Vector3(-1.45, 0.0, 0.45)],
		[0.36, Vector3(-1.55, -0.45, -0.35)],
		[0.85, Vector3(-1.50, -0.50, -0.40)],
		[1.45, Vector3(-1.50, -0.45, -0.35)],
	])
	_add_rot_track(js, "Skeleton3D:forearm_l", [
		[0.0, Vector3(-0.65, 0, 0)],
		[0.18, Vector3(-0.20, 0, 0)],
		[0.38, Vector3(-0.95, 0.35, 0)],
		[1.45, Vector3(-1.05, 0.35, 0)],
	])
	_add_rot_track(js, "Skeleton3D:forearm_r", [
		[0.0, Vector3(-0.65, 0, 0)],
		[0.18, Vector3(-0.20, 0, 0)],
		[0.38, Vector3(-0.95, -0.35, 0)],
		[1.45, Vector3(-1.05, -0.35, 0)],
	])
	lib.add_animation("jumpscare", js)

	_anim_player.add_animation_library("", lib)


func _add_rot_track(anim: Animation, path: String, keys: Array) -> void:
	var track_idx: int = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(track_idx, path)
	for k in keys:
		anim.rotation_track_insert_key(track_idx, float(k[0]), Quaternion.from_euler(k[1]))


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


func _make_capsule(mat: Material, r: float, h: float, pos: Vector3, sc: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	m.mesh = c
	m.material_override = mat
	m.position = pos
	m.scale = sc
	return m


func _make_cyl(mat: Material, tr: float, br: float, h: float, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = tr
	c.bottom_radius = br
	c.height = h
	m.mesh = c
	m.material_override = mat
	m.position = pos
	return m


func _make_sphere(mat: Material, r: float, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	m.mesh = s
	m.material_override = mat
	m.position = pos
	return m
