extends Node3D
## Prologo jugable dentro del asset completo Abandoned_House.glb:
## Exterior con calle mojada, faroles, casas vecinas, lluvia 3D y cesped animado con viento.
## Historia: llamada ($1B deuda + divorcio) -> nevera -> apagon -> emboscada al voltearse -> inconsciencia.

enum Stage {
	PEACEFUL,
	PHONE_RINGING,
	ON_CALL,
	FIND_ALCOHOL,
	POWER_OUT_WAIT_TURN,
	FRIDGE_AMBUSH,
	UNCONSCIOUS,
}

const MOVE_SPEED := 3.8
const MOUSE_SENS := 0.0024
const PLAYER_FLOOR_Y := 0.95
const DOOR_OPEN_ANGLE := 1.48
const DOOR_THRESHOLD_POS := Vector3(6.50, 0.95, 8.04)
const GRASS_WIND_SHADER := preload("res://shaders/grass_wind.gdshader")
const CONVEX_FURNITURE_GROUPS := ["Sillones", "Mesas", "Libreros", "Estanterias", "Lavanderia", "Television "]
const CONVEX_FURNITURE_NAMES := [
	"Cama", "Closet_003", "Cofre", "Colchon", "Estufa", "Refrigerador",
	"Lavadora", "Secadora_001", "Lavadero", "Bañera", "Tasa_baño", "Bote_Basura"
]
const TRIMESH_STRUCTURE_NAMES := [
	"Casa", "Pared_Cocina", "Pared_Baño_001", "Piso_001", "Piso_Cocina",
	"Piso_Baño_001", "Piso_Sotano", "Patio", "Pisina", "E", "E_001",
	"Escaleras_Pisina", "Barandal", "Puerta_R", "a"
]

@onready var player: CharacterBody3D = $Player
@onready var head: Node3D = $Player/Head
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var interact_ray: RayCast3D = $Player/Head/Camera3D/InteractRay

@onready var house_root: Node3D = $AbandonedHouse
@onready var exterior_world: Node3D = $ExteriorWorld
@onready var living_light: OmniLight3D = $LivingLight
@onready var hall_light: OmniLight3D = $HallLight
@onready var kitchen_light: OmniLight3D = $KitchenLight
@onready var phone_node: StaticBody3D = $Phone
@onready var phone_light: OmniLight3D = $Phone/PhoneLight
@onready var fridge_interact: StaticBody3D = $FridgeInteract
@onready var fridge_light: OmniLight3D = $FridgeInteract/FridgeInteriorLight
@onready var alcohol_bottle: MeshInstance3D = $FridgeInteract/AlcoholBottle
@onready var entity_node: Node3D = $Entity
@onready var entity_rig: Node3D = $Entity/Rig

@onready var vhs_overlay: ColorRect = $IntroHUD/VHSOverlay
@onready var mission_lbl: Label = $IntroHUD/MissionPanel/MissionLabel
@onready var prompt_lbl: Label = $IntroHUD/PromptLabel
@onready var skip_btn: Button = $IntroHUD/SkipButton
@onready var dlg_panel: PanelContainer = $IntroHUD/DialoguePanel
@onready var dlg_speaker: Label = $IntroHUD/DialoguePanel/VBox/SpeakerLabel
@onready var dlg_text: Label = $IntroHUD/DialoguePanel/VBox/TextLabel
@onready var blackout: ColorRect = $IntroHUD/Blackout

var _fridge_door_mesh: Node3D
var _front_door_mesh: MeshInstance3D
var _door_collider_pivot: Node3D
var _door_interact: StaticBody3D
var _door_collision: CollisionShape3D
var _door_open: bool = false
var _door_animating: bool = false
var _phone_ring_3d: AudioStreamPlayer3D
var _rain_audio: AudioStreamPlayer
var _rain_vol_db: float = -20.5
var _rain_cutoff: float = 720.0
var _stage: Stage = Stage.PEACEFUL
var _pitch: float = 0.0
var _time: float = 0.0
var _ring_timer: float = 0.0
var _despair_intensity: float = 0.0
var _jumpscare_timer: float = 0.0
var _phone_base_x: float = 3.22


func _ready() -> void:
	GameState.play_mode = GameState.PlayMode.GAME_OVER
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.floor_max_angle = 0.0
	skip_btn.pressed.connect(_finish_intro)

	_setup_audio_listener()
	_setup_house_asset()
	_setup_exterior_neighborhood()
	_setup_exterior_bounds()
	_setup_animated_grass()
	_setup_rain_particles()
	_setup_phone_3d_audio()
	_setup_rain_audio()

	# Orientar al jugador hacia la mesa de la sala
	player.look_at(Vector3(phone_node.global_position.x, player.global_position.y, phone_node.global_position.z), Vector3.UP)

	var mat := vhs_overlay.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("sanity_ratio", 1.0)
		mat.set_shader_parameter("power_on", 1.0)

	_show_dialogue("Tu", "Por fin una noche tranquila en casa... Solo quiero descansar.", false, 2.2)
	await get_tree().create_timer(2.4).timeout
	if not is_inside_tree() or _stage != Stage.PEACEFUL:
		return
	_start_phone_ringing()


func _setup_house_asset() -> void:
	if house_root == null:
		return

	var grass_mat := ShaderMaterial.new()
	grass_mat.shader = GRASS_WIND_SHADER
	grass_mat.set_shader_parameter("wind_strength", 0.14)
	grass_mat.set_shader_parameter("wind_speed", 2.8)

	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.28, 0.28, 0.30)
	road_mat.albedo_texture = load("res://assets/textures/asphalt_02/Diffuse.jpg") as Texture2D
	road_mat.normal_enabled = true
	road_mat.normal_texture = load("res://assets/textures/asphalt_02/nor_gl.jpg") as Texture2D
	road_mat.roughness_texture = load("res://assets/textures/asphalt_02/Rough.jpg") as Texture2D
	road_mat.roughness = 0.32
	road_mat.uv1_scale = Vector3(0.2, 0.2, 0.2)
	road_mat.uv1_triplanar = true

	_process_house_node(house_root, grass_mat, road_mat)

	# Alinear telefono sobre Mesa_002 y nevera sobre Refrigerador
	var mesa := _find_node_recursive(house_root, "Mesa_002") as MeshInstance3D
	if mesa:
		var aabb: AABB = mesa.get_aabb()
		var top_pos: Vector3 = mesa.global_transform * Vector3(0.0, aabb.end.y, 0.0)
		phone_node.global_position = Vector3(top_pos.x, top_pos.y + 0.015, top_pos.z)
		_phone_base_x = phone_node.position.x

	var refri := _find_node_recursive(house_root, "Refrigerador") as MeshInstance3D
	if refri:
		fridge_interact.global_position = refri.global_position
	_fridge_door_mesh = _find_node_recursive(house_root, "Puerta_R_001") as Node3D

	_setup_front_door()

	# Lamparas de techo limpias en las habitaciones
	var lamp_scene := load("res://assets/models/exterior/modern_ceiling_lamp_01/modern_ceiling_lamp_01.gltf") as PackedScene
	if lamp_scene:
		for lp in [Vector3(4.2, 2.85, 5.2), Vector3(2.2, 2.85, 0.0), Vector3(-0.4, 2.85, -5.0)]:
			var l := lamp_scene.instantiate() as Node3D
			l.position = lp
			l.scale = Vector3.ONE * 0.75
			exterior_world.add_child(l)


func _process_house_node(node: Node, grass_mat: ShaderMaterial, road_mat: StandardMaterial3D) -> void:
	var p_name: String = node.get_parent().name if node.get_parent() != null else ""
	if node.name in ["Arboles_001", "Muro"]:
		if node is Node3D:
			(node as Node3D).visible = false
		return

	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if p_name == "grass":
			mi.material_override = grass_mat
		elif mi.name.begins_with("Carretera"):
			mi.material_override = road_mat
			mi.create_trimesh_collision()
		elif mi.name != "Puerta" and mi.name != "Puerta_R_001":
			# Muebles con colision solida convexa: evita huecos trimesh donde el jugador queda atrapado dentro
			if (p_name in CONVEX_FURNITURE_GROUPS) or (mi.name in CONVEX_FURNITURE_NAMES):
				mi.create_convex_collision(true, true)
			else:
				var should_trimesh: bool = (
					(mi.name in TRIMESH_STRUCTURE_NAMES)
					or mi.name.begins_with("Marco")
					or p_name == "Colision"
				)
				if should_trimesh:
					mi.create_trimesh_collision()
					if mi.name == "Casa" or mi.name.begins_with("Pared") or mi.name.begins_with("Marco"):
						_enable_concave_backface_collision(mi)
	for c in node.get_children():
		_process_house_node(c, grass_mat, road_mat)


func _enable_concave_backface_collision(mesh_inst: MeshInstance3D) -> void:
	for c in mesh_inst.get_children():
		if c is StaticBody3D:
			for cs in c.get_children():
				if cs is CollisionShape3D and cs.shape is ConcavePolygonShape3D:
					(cs.shape as ConcavePolygonShape3D).backface_collision = true


func _setup_audio_listener() -> void:
	var listener := AudioListener3D.new()
	camera.add_child(listener)
	listener.make_current()


func _setup_front_door() -> void:
	_front_door_mesh = _find_node_recursive(house_root, "Puerta") as MeshInstance3D
	if _front_door_mesh == null:
		return
	_door_open = false
	_front_door_mesh.rotation.y = 0.0

	var local_aabb: AABB = _front_door_mesh.get_aabb()
	var closed_aabb: AABB = _front_door_mesh.global_transform * local_aabb
	var hinge_pos: Vector3 = _front_door_mesh.global_position
	var box_center_world: Vector3 = closed_aabb.position + closed_aabb.size * 0.5

	_door_collider_pivot = Node3D.new()
	_door_collider_pivot.name = "FrontDoorPivot"
	_door_collider_pivot.position = hinge_pos
	exterior_world.add_child(_door_collider_pivot)

	_door_interact = StaticBody3D.new()
	_door_interact.name = "FrontDoorInteract"
	_door_interact.position = box_center_world - hinge_pos
	_door_interact.set_meta("interact_id", "front_door")
	_door_collider_pivot.add_child(_door_interact)

	_door_collision = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(closed_aabb.size.x, 0.92), maxf(closed_aabb.size.y, 2.13), 0.12)
	_door_collision.shape = box
	_door_interact.add_child(_door_collision)


func _setup_phone_3d_audio() -> void:
	_phone_ring_3d = AudioStreamPlayer3D.new()
	_phone_ring_3d.name = "PhoneRing3D"
	_phone_ring_3d.stream = AudioManager.create_phone_ring_stream()
	_phone_ring_3d.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_phone_ring_3d.unit_size = 1.6
	_phone_ring_3d.max_distance = 17.0
	_phone_ring_3d.max_db = 2.0
	_phone_ring_3d.volume_db = 0.0
	phone_node.add_child(_phone_ring_3d)


func _setup_rain_audio() -> void:
	_rain_audio = AudioStreamPlayer.new()
	_rain_audio.name = "RainAudio"
	_rain_audio.bus = "Rain"
	_rain_audio.stream = AudioManager.create_rain_stream(4.0)
	_rain_audio.volume_db = 0.0
	add_child(_rain_audio)
	AudioManager.set_rain_occlusion(_rain_vol_db, _rain_cutoff)
	_rain_audio.play()


func _setup_exterior_neighborhood() -> void:
	# Casas vecinas ligeras (evita duplicar 13MB x 3 en VRAM para mantener 60 FPS)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.28, 0.25, 0.23)
	wall_mat.albedo_texture = load("res://assets/textures/concrete_wall_005/Diffuse.jpg") as Texture2D
	wall_mat.roughness = 0.9
	wall_mat.uv1_triplanar = true

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.18, 0.12, 0.09)
	roof_mat.albedo_texture = load("res://assets/textures/dark_wooden_planks/Diffuse.jpg") as Texture2D
	roof_mat.roughness = 0.85
	roof_mat.uv1_triplanar = true

	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = Color(1.0, 0.78, 0.38)
	win_mat.emission_enabled = true
	win_mat.emission = Color(1.0, 0.68, 0.28)
	win_mat.emission_energy_multiplier = 2.2

	var neighbor_spots: Array[Array] = [
		[Vector3(-28.0, 0.0, 2.0), 0.0],
		[Vector3(30.0, 0.0, 2.0), 0.0],
		[Vector3(-12.0, 0.0, 42.0), PI],
		[Vector3(14.0, 0.0, 42.0), PI],
	]
	for cfg in neighbor_spots:
		var nh := Node3D.new()
		nh.position = cfg[0]
		nh.rotation.y = cfg[1]
		exterior_world.add_child(nh)

		var body := MeshInstance3D.new()
		var bmesh := BoxMesh.new()
		bmesh.size = Vector3(13.0, 6.2, 11.0)
		body.mesh = bmesh
		body.material_override = wall_mat
		body.position = Vector3(0, 2.9, 0)
		nh.add_child(body)

		var roof := MeshInstance3D.new()
		var rmesh := PrismMesh.new()
		rmesh.size = Vector3(14.0, 3.2, 12.0)
		roof.mesh = rmesh
		roof.material_override = roof_mat
		roof.position = Vector3(0, 7.6, 0)
		nh.add_child(roof)

		for wx in [-3.2, 3.2]:
			var win := MeshInstance3D.new()
			var wmesh := BoxMesh.new()
			wmesh.size = Vector3(2.2, 1.8, 0.15)
			win.mesh = wmesh
			win.material_override = win_mat
			win.position = Vector3(wx, 2.8, 5.52)
			nh.add_child(win)

	# Postes con faroles (industrial_wall_lamp.gltf) iluminando la calle mojada
	var lamp_scene := load("res://assets/models/exterior/industrial_wall_lamp/industrial_wall_lamp.gltf") as PackedScene
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.10, 0.11, 0.12)
	pole_mat.metallic = 0.85
	pole_mat.roughness = 0.45

	for lx in [-14.0, 0.0, 14.0]:
		var post := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.08
		cyl.bottom_radius = 0.11
		cyl.height = 5.2
		post.mesh = cyl
		post.material_override = pole_mat
		post.position = Vector3(lx, 1.8, 21.0)
		exterior_world.add_child(post)

		if lamp_scene:
			var lamp := lamp_scene.instantiate() as Node3D
			lamp.position = Vector3(lx, 4.2, 21.3)
			lamp.scale = Vector3.ONE * 1.5
			exterior_world.add_child(lamp)

		var spot := SpotLight3D.new()
		spot.position = Vector3(lx, 4.1, 21.3)
		spot.rotation_degrees = Vector3(-82.0, 0.0, 0.0)
		spot.light_color = Color(1.0, 0.82, 0.52)
		spot.light_energy = 8.5
		spot.spot_range = 16.0
		spot.spot_angle = 52.0
		exterior_world.add_child(spot)


func _setup_exterior_bounds() -> void:
	# Paredes invisibles alrededor de la casa, patio y calle para no andar infinitamente
	var bounds := StaticBody3D.new()
	bounds.name = "ExteriorBounds"
	exterior_world.add_child(bounds)

	var walls: Array[Array] = [
		[Vector3(2.0, 2.5, -16.0), Vector3(44.0, 8.0, 0.6)],
		[Vector3(2.0, 2.5, 24.5), Vector3(44.0, 8.0, 0.6)],
		[Vector3(-18.5, 2.5, 4.0), Vector3(0.6, 8.0, 42.0)],
		[Vector3(22.5, 2.5, 4.0), Vector3(0.6, 8.0, 42.0)],
	]
	for w in walls:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = w[1]
		cs.shape = box
		cs.position = w[0]
		bounds.add_child(cs)


func _setup_animated_grass() -> void:
	var grass_scene := load("res://assets/models/exterior/grass_medium_01/grass_medium_01.gltf") as PackedScene
	var fern_scene := load("res://assets/models/exterior/fern_02/fern_02.gltf") as PackedScene
	var wind_mat := ShaderMaterial.new()
	wind_mat.shader = GRASS_WIND_SHADER
	wind_mat.set_shader_parameter("wind_strength", 0.16)
	wind_mat.set_shader_parameter("wind_speed", 3.0)

	var grass_mesh: Mesh = _extract_first_mesh(grass_scene)
	if grass_mesh:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = grass_mesh
		mm.instance_count = 64
		for i in range(mm.instance_count):
			var px: float = randf_range(-16.0, 20.0)
			var pz: float = randf_range(10.5, 20.5)
			var xf := Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.9, 1.5)), Vector3(px, -0.35, pz))
			mm.set_instance_transform(i, xf)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = wind_mat
		exterior_world.add_child(mmi)

	var fern_mesh: Mesh = _extract_first_mesh(fern_scene)
	if fern_mesh:
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.mesh = fern_mesh
		mm2.instance_count = 16
		for i in range(mm2.instance_count):
			var px: float = randf_range(-14.0, 20.0)
			var pz: float = randf_range(10.0, 19.0)
			var xf := Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * randf_range(0.8, 1.3)), Vector3(px, -0.35, pz))
			mm2.set_instance_transform(i, xf)
		var mmi2 := MultiMeshInstance3D.new()
		mmi2.multimesh = mm2
		mmi2.material_override = wind_mat
		exterior_world.add_child(mmi2)


func _extract_first_mesh(scene: PackedScene) -> Mesh:
	if scene == null:
		return null
	var root := scene.instantiate()
	var found: Mesh = _find_mesh_in(root)
	root.queue_free()
	return found


func _find_mesh_in(n: Node) -> Mesh:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		return (n as MeshInstance3D).mesh
	for c in n.get_children():
		var m := _find_mesh_in(c)
		if m:
			return m
	return null


func _setup_rain_particles() -> void:
	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.015, 0.42, 0.015)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.albedo_color = Color(0.65, 0.78, 0.95, 0.45)
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mesh.material = drop_mat

	# Emisores estrictamente fuera de Casa (x in [-22.6, 13.7], z in [-12.7, 8.2]) para no entrar dentro
	var rain_zones: Array[Array] = [
		[420, Vector3(2.0, 9.5, 19.0), Vector3(24.0, 0.5, 10.1), Vector3(-0.02, -1.0, 0.03), AABB(Vector3(-28, -11, -12), Vector3(56, 22, 26))],
		[140, Vector3(-4.0, 9.5, -19.5), Vector3(20.0, 0.5, 5.8), Vector3(-0.02, -1.0, -0.02), AABB(Vector3(-24, -11, -8), Vector3(48, 22, 16))],
		[90, Vector3(19.5, 9.5, -2.0), Vector3(5.0, 0.5, 10.8), Vector3(0.02, -1.0, 0.02), AABB(Vector3(-8, -11, -13), Vector3(16, 22, 26))],
	]
	for zone in rain_zones:
		var rain := GPUParticles3D.new()
		rain.amount = zone[0]
		rain.lifetime = 1.0
		rain.position = zone[1]
		rain.visibility_aabb = zone[4]

		var pmat := ParticleProcessMaterial.new()
		pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pmat.emission_box_extents = zone[2]
		pmat.direction = zone[3]
		pmat.spread = 1.2
		pmat.initial_velocity_min = 14.5
		pmat.initial_velocity_max = 17.5
		pmat.gravity = Vector3(0, -9.8, 0)
		rain.process_material = pmat
		rain.draw_pass_1 = drop_mesh
		exterior_world.add_child(rain)


func _find_node_recursive(node: Node, target_name: String) -> Node:
	if node.name == target_name:
		return node
	for c in node.get_children():
		var found := _find_node_recursive(c, target_name)
		if found:
			return found
	return null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		_finish_intro()
		return

	if _stage == Stage.ON_CALL or _stage == Stage.FRIDGE_AMBUSH or _stage == Stage.UNCONSCIOUS:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = MOUSE_SENS * SaveManager.mouse_sensitivity
		player.rotate_y(-event.relative.x * sens)
		_pitch = clamp(_pitch - event.relative.y * sens, -1.25, 1.25)
		head.rotation.x = _pitch
	elif event.is_action_pressed("interact"):
		_try_interact()


func _physics_process(delta: float) -> void:
	_time += delta
	_update_immersive_audio(delta)

	if _stage == Stage.PHONE_RINGING:
		_ring_timer -= delta
		phone_node.position.x = _phone_base_x + sin(_time * 48.0) * 0.008
		phone_light.light_energy = 1.6 if fmod(_time, 0.8) < 0.4 else 0.2
		if _ring_timer <= 0.0:
			_ring_timer = 1.9
			if _phone_ring_3d:
				_phone_ring_3d.play()

	if _stage == Stage.FIND_ALCOHOL:
		_despair_intensity = min(1.0, _despair_intensity + delta * 0.35)
		camera.position.y = sin(_time * 2.8) * 0.015 * _despair_intensity
		camera.rotation.z = sin(_time * 1.4) * 0.018 * _despair_intensity
		living_light.light_energy = lerpf(2.6, 1.0, _despair_intensity)
		hall_light.light_energy = lerpf(2.0, 0.8, _despair_intensity)
		kitchen_light.light_energy = lerpf(2.4, 0.85, _despair_intensity)
		var mat := vhs_overlay.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("sanity_ratio", lerpf(1.0, 0.42, _despair_intensity))

	if _stage == Stage.POWER_OUT_WAIT_TURN:
		fridge_light.light_energy = 1.1 if randf() > 0.12 else 0.15
		if entity_node and entity_node.visible:
			var to_cam: Vector3 = camera.global_position - entity_node.global_position
			entity_node.rotation.y = atan2(to_cam.x, to_cam.z)
			var cam_fwd: Vector3 = -camera.global_transform.basis.z
			var dir_to_entity: Vector3 = (entity_node.global_position + Vector3(0, 0.55, 0) - camera.global_position).normalized()
			if cam_fwd.dot(dir_to_entity) > 0.55:
				_trigger_turn_jumpscare()

	if _stage == Stage.FRIDGE_AMBUSH and _jumpscare_timer > 0.0:
		_jumpscare_timer -= delta
		camera.position = Vector3(randf_range(-0.045, 0.045), randf_range(-0.045, 0.045), 0.0)
		fridge_light.light_color = Color(1.0, 0.14, 0.14)
		fridge_light.light_energy = 7.5 if randf() > 0.3 else 0.8
		if entity_node and entity_node.visible:
			var cam_fwd: Vector3 = -head.global_transform.basis.z
			cam_fwd.y = 0.0
			if cam_fwd.length_squared() < 0.001:
				cam_fwd = Vector3.FORWARD
			cam_fwd = cam_fwd.normalized()
			var target_pos: Vector3 = camera.global_position + cam_fwd * 0.54 + Vector3(0.0, -0.70, 0.0)
			entity_node.global_position = entity_node.global_position.lerp(target_pos, delta * 18.0)
			var to_cam: Vector3 = camera.global_position - entity_node.global_position
			entity_node.rotation.y = atan2(to_cam.x, to_cam.z)
			if entity_rig and entity_rig.has_method("get_face_global_position"):
				camera.look_at(entity_rig.get_face_global_position(), Vector3.UP)
				camera.rotate_object_local(Vector3.FORWARD, sin(_time * 32.0) * 0.15)
		return

	if _stage == Stage.ON_CALL or _stage == Stage.FRIDGE_AMBUSH or _stage == Stage.UNCONSCIOUS:
		return

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis: Basis = player.global_transform.basis
	var direction: Vector3 = (basis.z * input_dir.y + basis.x * input_dir.x).normalized()
	player.velocity.x = direction.x * MOVE_SPEED
	player.velocity.z = direction.z * MOVE_SPEED
	player.velocity.y = 0.0
	player.move_and_slide()
	player.global_position.y = PLAYER_FLOOR_Y

	_update_prompt()


func _update_prompt() -> void:
	if not interact_ray.is_colliding():
		prompt_lbl.text = ""
		return
	var col := interact_ray.get_collider()
	if col == null or not col.has_meta("interact_id"):
		prompt_lbl.text = ""
		return
	var id: String = col.get_meta("interact_id")
	if id == "phone" and _stage == Stage.PHONE_RINGING:
		prompt_lbl.text = "[E] Contestar telefono"
	elif id == "fridge" and _stage == Stage.FIND_ALCOHOL:
		prompt_lbl.text = "[E] Abrir nevera y tomar alcohol"
	elif id == "front_door":
		prompt_lbl.text = "[E] Cerrar puerta" if _door_open else "[E] Abrir puerta"
	else:
		prompt_lbl.text = ""


func _try_interact() -> void:
	if not interact_ray.is_colliding():
		return
	var col := interact_ray.get_collider()
	if col == null or not col.has_meta("interact_id"):
		return
	var id: String = col.get_meta("interact_id")
	if id == "phone" and _stage == Stage.PHONE_RINGING:
		_run_phone_call_sequence()
	elif id == "fridge" and _stage == Stage.FIND_ALCOHOL:
		_run_fridge_power_out_sequence()
	elif id == "front_door":
		_toggle_front_door()


func _toggle_front_door() -> void:
	if _front_door_mesh == null or _door_animating:
		return
	_door_animating = true
	_door_open = not _door_open
	AudioManager.play_door_creak(_door_open)
	if _door_collision:
		_door_collision.disabled = true

	var target_yaw: float = DOOR_OPEN_ANGLE if _door_open else 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_front_door_mesh, "rotation:y", target_yaw, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if _door_collider_pivot:
		tw.tween_property(_door_collider_pivot, "rotation:y", target_yaw, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.finished.connect(func():
		_door_animating = false
		if not _door_open:
			var dx: float = absf(player.global_position.x - DOOR_THRESHOLD_POS.x)
			var dz: float = player.global_position.z - DOOR_THRESHOLD_POS.z
			if dx < 0.72 and absf(dz) < 0.45:
				player.global_position.z = DOOR_THRESHOLD_POS.z + (0.52 if dz >= 0.0 else -0.52)
		if _door_collision:
			_door_collision.disabled = false
	)


func _update_immersive_audio(delta: float) -> void:
	var p: Vector3 = player.global_position
	var in_house: bool = (p.x >= -22.6 and p.x <= 13.72 and p.z >= -12.7 and p.z <= 8.12)
	var target_vol: float = -20.5
	var target_cutoff: float = 720.0
	if not in_house:
		target_vol = -5.5
		target_cutoff = 15500.0
	elif _door_open:
		var door_dist: float = p.distance_to(DOOR_THRESHOLD_POS)
		var open_factor: float = clampf(1.0 - door_dist / 9.0, 0.0, 1.0)
		target_vol = lerpf(-18.5, -9.0, open_factor)
		target_cutoff = lerpf(1100.0, 7200.0, open_factor)

	_rain_vol_db = lerpf(_rain_vol_db, target_vol, minf(1.0, delta * 6.0))
	_rain_cutoff = lerpf(_rain_cutoff, target_cutoff, minf(1.0, delta * 6.0))
	AudioManager.set_rain_occlusion(_rain_vol_db, _rain_cutoff)

	if _phone_ring_3d:
		if not in_house:
			_phone_ring_3d.volume_db = -3.0 if _door_open else -8.0
		else:
			_phone_ring_3d.volume_db = 0.0


func _start_phone_ringing() -> void:
	_stage = Stage.PHONE_RINGING
	_ring_timer = 0.0
	mission_lbl.text = "Mision: Contesta el telefono en la mesa de la sala [E]  (WASD + Mouse)"
	_show_dialogue("Tu", "¿Quien llama a esta hora...?", false, 2.2)


func _run_phone_call_sequence() -> void:
	_stage = Stage.ON_CALL
	prompt_lbl.text = ""
	if _phone_ring_3d:
		_phone_ring_3d.stop()
	phone_node.position.x = _phone_base_x
	phone_light.light_energy = 0.4
	AudioManager.play_switch_click()
	mission_lbl.text = "En llamada..."

	var focus_tw := create_tween()
	focus_tw.tween_property(head, "rotation:x", -0.45, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await _play_line("Esposa", "¿Alo? Escuchame bien... Acabo de revisar todas las cuentas del banco.", true, 3.2)
	if not is_inside_tree():
		return
	await _play_line("Tu", "Cariño, te juro que esta vez voy a arreglarlo, solo dame unos dias—", false, 3.0)
	if not is_inside_tree():
		return
	await _play_line("Esposa", "¡¿Unos dias?! ¡Debemos 1.000.000.000 de dolares! Nos lo van a quitar TODO.", true, 3.6)
	if not is_inside_tree():
		return
	await _play_line("Esposa", "Ya no aguanto mas tus deudas ni tus mentiras. Quiero el divorcio. No quiero saber nada mas de ti.", true, 4.0)
	if not is_inside_tree():
		return

	AudioManager.play_phone_hangup()
	phone_light.light_energy = 0.0
	await _play_line("Tu", "No... mil millones... Lo perdi todo... Mi cabeza va a estallar...", false, 3.0)
	if not is_inside_tree():
		return

	var reset_tw := create_tween()
	reset_tw.tween_property(head, "rotation:x", 0.0, 0.3)
	_pitch = 0.0

	_stage = Stage.FIND_ALCOHOL
	mission_lbl.text = "Mision: Ve a la cocina y abre el refrigerador por alcohol [E]"


func _run_fridge_power_out_sequence() -> void:
	_stage = Stage.ON_CALL
	prompt_lbl.text = ""
	mission_lbl.text = ""
	AudioManager.play_switch_click()

	alcohol_bottle.visible = true
	fridge_light.light_energy = 2.6
	if _fridge_door_mesh:
		var door_tw := create_tween()
		door_tw.tween_property(_fridge_door_mesh, "rotation:y", _fridge_door_mesh.rotation.y + 1.4, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await _play_line("Tu", "Solo necesito un trago para olvidar esta pesadilla...", false, 1.9)
	if not is_inside_tree():
		return

	# Se va la luz, pero NO ataca todavia: aparece detras del jugador esperando que se voltee
	AudioManager.play_power_down()
	living_light.light_energy = 0.0
	hall_light.light_energy = 0.0
	kitchen_light.light_energy = 0.0
	var vhs_mat := vhs_overlay.material as ShaderMaterial
	if vhs_mat:
		vhs_mat.set_shader_parameter("power_on", 0.0)
		vhs_mat.set_shader_parameter("sanity_ratio", 0.2)

	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	entity_node.global_position = player.global_position - fwd * 1.55 + Vector3(0.0, 0.1, 0.0)
	entity_node.visible = true

	_stage = Stage.POWER_OUT_WAIT_TURN
	mission_lbl.text = "Se fue la luz... Volteate para ver que hay detras de ti."
	_show_dialogue("Tu", "¿Que fue ese corte de luz...? Siento algo respirando justo detras de mi.", false, 3.0)


func _trigger_turn_jumpscare() -> void:
	if _stage == Stage.FRIDGE_AMBUSH or _stage == Stage.UNCONSCIOUS:
		return
	_stage = Stage.FRIDGE_AMBUSH
	mission_lbl.text = ""
	_jumpscare_timer = 1.45
	AudioManager.play_jumpscare_scream()
	if entity_rig and entity_rig.has_method("trigger_jumpscare"):
		entity_rig.trigger_jumpscare()

	var fov_tw := create_tween()
	fov_tw.tween_property(camera, "fov", 46.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var vhs_mat := vhs_overlay.material as ShaderMaterial
	if vhs_mat:
		vhs_mat.set_shader_parameter("sanity_ratio", 0.0)

	await get_tree().create_timer(1.45).timeout
	if not is_inside_tree():
		return

	_stage = Stage.UNCONSCIOUS
	blackout.visible = true
	await _play_line("La Entidad", "No debiste apostar lo que ya no tenias... Ahora jugaras en MI mesa.", true, 3.0)
	if not is_inside_tree():
		return
	_finish_intro()


func _play_line(speaker: String, text: String, is_urgent: bool, duration: float) -> void:
	_show_dialogue(speaker, text, is_urgent, duration)
	await get_tree().create_timer(duration).timeout


func _show_dialogue(speaker: String, text: String, is_urgent: bool, duration: float) -> void:
	dlg_speaker.text = speaker.to_upper()
	dlg_speaker.add_theme_color_override("font_color", Color(0.98, 0.34, 0.34) if is_urgent else Color(0.64, 0.86, 0.98))
	dlg_text.text = text
	dlg_panel.visible = true
	AudioManager.play_voice_blip(is_urgent)

	var captured_text: String = text
	get_tree().create_timer(duration).timeout.connect(func():
		if is_inside_tree() and dlg_text.text == captured_text:
			dlg_panel.visible = false
	)


func _exit_tree() -> void:
	if _rain_audio:
		_rain_audio.stop()
	AudioManager.set_rain_occlusion(-80.0, 18000.0)


func _finish_intro() -> void:
	if _rain_audio:
		_rain_audio.stop()
	AudioManager.set_rain_occlusion(-80.0, 18000.0)
	GameState.start_new_run(true)
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")
