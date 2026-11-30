extends Node3D
## Controlador principal de la habitacion 3D, jugador en primera persona,
## iluminacion dinamica de terror e interacciones con el entorno.

const MOVE_SPEED := 3.6
const MOUSE_SENS := 0.0024

@onready var player: CharacterBody3D = $Player
@onready var head: Node3D = $Player/Head
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var flashlight: SpotLight3D = $Player/Head/Camera3D/Flashlight
@onready var interact_ray: RayCast3D = $Player/Head/Camera3D/InteractRay
@onready var overhead_light: SpotLight3D = $Room/OverheadLamp/SpotLight3D
@onready var candle_light: OmniLight3D = $Room/Table/CandleLight
@onready var entity_node: Node3D = $Room/Entity
@onready var entity_rig: Node3D = $Room/Entity/Rig
@onready var entity_col: CollisionShape3D = $Room/Entity/EntityCollider/CollisionShape3D
@onready var corner_shadow: StaticBody3D = $Room/CornerShadow
@onready var shadow_col: CollisionShape3D = $Room/CornerShadow/CollisionShape3D
@onready var fuse_led: MeshInstance3D = $Room/FuseBox/StatusLED
@onready var door_mesh: MeshInstance3D = $Room/LockedDoor/DoorMesh
@onready var hud: CanvasLayer = $TableHUD

var _seated_pos := Vector3(0.0, 0.95, 1.15)
var _stand_pos := Vector3(0.0, 0.95, 1.95)
var _lamp_time: float = 0.0
var _pitch: float = 0.0
var _jumpscare_timer: float = 0.0


func _ready() -> void:
	if GameState.play_mode == GameState.PlayMode.GAME_OVER:
		GameState.start_new_run(false)
	_apply_graphics_quality()
	GameEvents.mode_changed.connect(_on_mode_changed)
	GameEvents.round_started.connect(_on_round_started)
	GameEvents.power_state_changed.connect(_on_power_state_changed)
	GameEvents.flashlight_changed.connect(_on_flashlight_changed)
	GameEvents.corner_shadow_changed.connect(_on_corner_shadow_changed)
	GameEvents.game_over.connect(_on_game_over)
	_on_mode_changed(true)
	_on_power_state_changed(GameState.power_on)
	_on_corner_shadow_changed(GameState.corner_shadow_active)
	if GameState.seal_level == 1 and GameState.current_score == 0 and GameState.turns_left == 4:
		_play_wake_up_camera()


func _play_wake_up_camera() -> void:
	hud.play_wake_up_animation()
	_pitch = -0.68
	head.rotation.x = _pitch
	camera.fov = 84.0
	camera.rotation.z = 0.09
	var tw := create_tween().set_parallel(true)
	tw.tween_property(head, "rotation:x", -0.22, 1.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(camera, "fov", 72.0, 1.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(camera, "rotation:z", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(func(): _pitch = -0.22)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.play_mode == GameState.PlayMode.GAME_OVER:
		return

	if event.is_action_pressed("stand_or_sit"):
		var going_seated: bool = GameState.play_mode != GameState.PlayMode.SEATED
		GameState.set_seated(going_seated)
		return

	if GameState.play_mode == GameState.PlayMode.STANDING:
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var sens: float = MOUSE_SENS * SaveManager.mouse_sensitivity
			player.rotate_y(-event.relative.x * sens)
			_pitch = clamp(_pitch - event.relative.y * sens, -1.25, 1.25)
			head.rotation.x = _pitch
		elif event.is_action_pressed("toggle_flashlight"):
			flashlight.visible = GameState.toggle_flashlight()
		elif event.is_action_pressed("interact"):
			_try_interact()


func _physics_process(delta: float) -> void:
	_animate_atmosphere(delta)

	if GameState.play_mode != GameState.PlayMode.STANDING:
		return

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis: Basis = player.global_transform.basis
	var direction: Vector3 = (basis.z * input_dir.y + basis.x * input_dir.x).normalized()

	player.velocity.x = direction.x * MOVE_SPEED
	player.velocity.z = direction.z * MOVE_SPEED
	player.velocity.y = 0.0
	player.move_and_slide()

	_update_interact_prompt()


func _animate_atmosphere(delta: float) -> void:
	_lamp_time += delta
	if _jumpscare_timer > 0.0:
		_jumpscare_timer -= delta
		camera.position = Vector3(randf_range(-0.04, 0.04), randf_range(-0.04, 0.04), 0.0)
		overhead_light.light_color = Color(1.0, 0.12, 0.12)
		overhead_light.light_energy = 9.0 if randf() > 0.3 else 1.5
		if entity_node:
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
				camera.rotate_object_local(Vector3.FORWARD, sin(_lamp_time * 32.0) * 0.15)
		return

	if GameState.power_on:
		var flicker: float = 1.0 if randf() > 0.015 else 0.45
		overhead_light.light_energy = 4.2 * flicker
		overhead_light.rotation.z = sin(_lamp_time * 1.4) * 0.04
	else:
		overhead_light.light_energy = 0.0

	candle_light.light_energy = 1.15 + sin(_lamp_time * 7.5) * 0.12

	if GameState.play_mode == GameState.PlayMode.SEATED:
		camera.position.y = sin(_lamp_time * 1.6) * 0.012
	else:
		camera.position.y = 0.0

	if entity_node:
		var damage_ratio: float = clamp(1.0 - float(GameState.soul) / float(max(1, GameState.max_soul)), 0.0, 1.0)
		var seal_approach: float = float(GameState.seal_level - 1) * 0.08
		var target_z: float = -1.25 + damage_ratio * 0.32 + seal_approach
		entity_node.position.z = lerpf(entity_node.position.z, target_z, delta * 1.8)
		entity_node.position.y = 1.05 + sin(_lamp_time * 1.1) * 0.025
		var target_scale: float = 1.0 + damage_ratio * 0.1 + float(GameState.seal_level - 1) * 0.04
		entity_node.scale = entity_node.scale.lerp(Vector3.ONE * target_scale, delta * 1.8)

		# Silueta sigue al jugador por la habitacion
		var to_cam: Vector3 = camera.global_position - entity_node.global_position
		var target_yaw: float = atan2(to_cam.x, to_cam.z)
		entity_node.rotation.y = lerp_angle(entity_node.rotation.y, target_yaw, delta * 3.5)

	if GameState.door_knocking and door_mesh:
		door_mesh.position.z = sin(_lamp_time * 32.0) * 0.012
	elif door_mesh:
		door_mesh.position.z = 0.0

	if corner_shadow and GameState.corner_shadow_active:
		var to_p: Vector3 = camera.global_position - corner_shadow.global_position
		corner_shadow.rotation.y = atan2(to_p.x, to_p.z)
		# Si el jugador ilumina directamente la sombra con la linterna encendida a menos de 4.8m
		if GameState.play_mode == GameState.PlayMode.STANDING and GameState.flashlight_on and to_p.length() < 4.8:
			var cam_fwd: Vector3 = -camera.global_transform.basis.z
			var dir_to_shadow: Vector3 = (corner_shadow.global_position - camera.global_position).normalized()
			if cam_fwd.dot(dir_to_shadow) > 0.88:
				GameState.resolve_corner_shadow()


func _update_interact_prompt() -> void:
	if not interact_ray.is_colliding():
		hud.set_interact_prompt("")
		return
	var collider := interact_ray.get_collider()
	if collider == null or not collider.has_meta("interact_id"):
		hud.set_interact_prompt("")
		return

	var id: String = collider.get_meta("interact_id")
	match id:
		"fuse_box":
			hud.set_interact_prompt("[E] Reparar caja de fusibles" if not GameState.power_on else "[E] Recargar bateria de linterna")
		"door":
			hud.set_interact_prompt("[E] Asegurar puerta" if GameState.door_knocking else "Puerta cerrada con llave")
		"drawer":
			hud.set_interact_prompt("[E] Registrar cajon" if GameState.drawer_has_loot else "Cajon vacio")
		"recorder":
			hud.set_interact_prompt("[E] Reproducir grabadora de cinta" if GameState.recorder_available else "Grabadora (Solo estatica)")
		"shadow":
			hud.set_interact_prompt("Ilumina con la linterna [F]!" if not GameState.flashlight_on else "[E] Disipar sombra")
		"table":
			hud.set_interact_prompt("[E] Volver a sentarse en la mesa")
		_:
			hud.set_interact_prompt("")


func _try_interact() -> void:
	if not interact_ray.is_colliding():
		return
	var collider := interact_ray.get_collider()
	if collider == null or not collider.has_meta("interact_id"):
		return

	var id: String = collider.get_meta("interact_id")
	match id:
		"fuse_box":
			GameState.resolve_fuse_box()
		"door":
			GameState.resolve_door_check()
		"drawer":
			var msg: String = GameState.search_drawer()
			GameEvents.room_event_resolved.emit("DRAWER", msg)
		"recorder":
			var msg: String = GameState.use_tape_recorder()
			GameEvents.room_event_resolved.emit("RECORDER", msg)
		"shadow":
			if GameState.flashlight_on:
				GameState.resolve_corner_shadow()
		"table":
			GameState.set_seated(true)


func _on_mode_changed(is_seated: bool) -> void:
	if GameState.play_mode == GameState.PlayMode.GAME_OVER:
		return
	if is_seated:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		player.global_position = _seated_pos
		player.rotation = Vector3.ZERO
		_pitch = -0.22
		head.rotation.x = _pitch
		flashlight.visible = false
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		player.global_position = _stand_pos
		_pitch = 0.0
		head.rotation.x = 0.0
		flashlight.visible = GameState.flashlight_on


func _on_power_state_changed(is_on: bool) -> void:
	var mat := fuse_led.get_active_material(0) as StandardMaterial3D
	if mat:
		mat.albedo_color = Color(0.15, 0.9, 0.25) if is_on else Color(0.95, 0.15, 0.15)
		mat.emission = mat.albedo_color


func _on_flashlight_changed(is_on: bool, _battery_pct: float) -> void:
	flashlight.visible = is_on and GameState.play_mode == GameState.PlayMode.STANDING


func _on_corner_shadow_changed(active: bool) -> void:
	if corner_shadow:
		corner_shadow.visible = active
	if shadow_col:
		shadow_col.disabled = not active


func _apply_graphics_quality() -> void:
	var we := $WorldEnvironment as WorldEnvironment
	if we and we.environment:
		we.environment.glow_enabled = SaveManager.graphics_quality >= 1
		we.environment.fog_enabled = SaveManager.graphics_quality >= 1
		overhead_light.shadow_enabled = SaveManager.graphics_quality >= 1
		candle_light.shadow_enabled = SaveManager.graphics_quality >= 2


func _on_round_started(_seal: int, _target: int) -> void:
	_jumpscare_timer = 0.0
	camera.fov = 72.0
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	overhead_light.light_color = Color(1, 0.88, 0.7)
	if entity_col:
		entity_col.disabled = false
	if entity_node:
		entity_node.position = Vector3(0.0, 1.05, -1.25)


func _on_game_over(won: bool, _reason: String, _seal: int, _shards: int) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not won:
		if entity_col:
			entity_col.disabled = true
		_jumpscare_timer = 1.45
		AudioManager.play_jumpscare_scream()
		if entity_rig and entity_rig.has_method("trigger_jumpscare"):
			entity_rig.trigger_jumpscare()
		var tw := create_tween()
		tw.tween_property(camera, "fov", 46.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
