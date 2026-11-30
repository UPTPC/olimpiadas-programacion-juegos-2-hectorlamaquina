extends Node3D
## Prologo jugable dentro de la casa antes de caer en La Mesa:
## Tranquilidad -> Llamada de esposa ($1,000,000,000 de deuda y divorcio) ->
## Desesperacion hacia la nevera por alcohol -> Jumpscare e inconsciencia.

enum Stage {
	PEACEFUL,
	PHONE_RINGING,
	ON_CALL,
	FIND_ALCOHOL,
	FRIDGE_AMBUSH,
	UNCONSCIOUS,
}

const MOVE_SPEED := 3.6
const MOUSE_SENS := 0.0024

@onready var player: CharacterBody3D = $Player
@onready var head: Node3D = $Player/Head
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var interact_ray: RayCast3D = $Player/Head/Camera3D/InteractRay

@onready var living_light: OmniLight3D = $House/LivingLight
@onready var kitchen_light: OmniLight3D = $House/KitchenLight
@onready var phone_node: StaticBody3D = $House/Phone
@onready var phone_light: OmniLight3D = $House/Phone/PhoneLight
@onready var fridge_door: Node3D = $House/Fridge/FridgeDoorPivot
@onready var fridge_light: OmniLight3D = $House/Fridge/FridgeInteriorLight
@onready var alcohol_bottle: MeshInstance3D = $House/Fridge/AlcoholBottle
@onready var entity_node: Node3D = $House/Entity
@onready var entity_rig: Node3D = $House/Entity/Rig

@onready var vhs_overlay: ColorRect = $IntroHUD/VHSOverlay
@onready var mission_lbl: Label = $IntroHUD/MissionPanel/MissionLabel
@onready var prompt_lbl: Label = $IntroHUD/PromptLabel
@onready var skip_btn: Button = $IntroHUD/SkipButton
@onready var dlg_panel: PanelContainer = $IntroHUD/DialoguePanel
@onready var dlg_speaker: Label = $IntroHUD/DialoguePanel/VBox/SpeakerLabel
@onready var dlg_text: Label = $IntroHUD/DialoguePanel/VBox/TextLabel
@onready var blackout: ColorRect = $IntroHUD/Blackout

var _stage: Stage = Stage.PEACEFUL
var _pitch: float = 0.0
var _time: float = 0.0
var _ring_timer: float = 0.0
var _despair_intensity: float = 0.0
var _jumpscare_timer: float = 0.0


func _ready() -> void:
	GameState.play_mode = GameState.PlayMode.GAME_OVER
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	skip_btn.pressed.connect(_finish_intro)

	var mat := vhs_overlay.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("sanity_ratio", 1.0)
		mat.set_shader_parameter("power_on", 1.0)

	_show_dialogue("Tu", "Por fin una noche tranquila en casa... Solo quiero descansar.", false, 2.2)
	await get_tree().create_timer(2.4).timeout
	if not is_inside_tree() or _stage != Stage.PEACEFUL:
		return
	_start_phone_ringing()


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

	if _stage == Stage.PHONE_RINGING:
		_ring_timer -= delta
		phone_node.position.x = -2.1 + sin(_time * 48.0) * 0.008
		phone_light.light_energy = 1.6 if fmod(_time, 0.8) < 0.4 else 0.2
		if _ring_timer <= 0.0:
			_ring_timer = 1.8
			AudioManager.play_phone_ring()

	if _stage == Stage.FIND_ALCOHOL:
		_despair_intensity = min(1.0, _despair_intensity + delta * 0.35)
		camera.position.y = sin(_time * 2.8) * 0.015 * _despair_intensity
		camera.rotation.z = sin(_time * 1.4) * 0.018 * _despair_intensity
		living_light.light_energy = lerpf(2.4, 1.05, _despair_intensity)
		kitchen_light.light_energy = lerpf(2.0, 0.9, _despair_intensity)
		var mat := vhs_overlay.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("sanity_ratio", lerpf(1.0, 0.42, _despair_intensity))

	if _stage == Stage.FRIDGE_AMBUSH and _jumpscare_timer > 0.0:
		_jumpscare_timer -= delta
		camera.position = Vector3(randf_range(-0.045, 0.045), randf_range(-0.045, 0.045), 0.0)
		fridge_light.light_color = Color(1.0, 0.14, 0.14)
		fridge_light.light_energy = 7.0 if randf() > 0.3 else 0.8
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
		_run_fridge_ambush_sequence()


func _start_phone_ringing() -> void:
	_stage = Stage.PHONE_RINGING
	_ring_timer = 0.0
	mission_lbl.text = "Mision: Contesta el telefono sobre la mesa [E]  (WASD + Mouse)"
	_show_dialogue("Tu", "¿Quien llama a esta hora...?", false, 2.2)


func _run_phone_call_sequence() -> void:
	_stage = Stage.ON_CALL
	prompt_lbl.text = ""
	phone_node.position.x = -2.1
	phone_light.light_energy = 0.4
	AudioManager.play_switch_click()
	mission_lbl.text = "En llamada..."

	# Acercar camara al telefono con animacion de atender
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
	mission_lbl.text = "Mision: Ve a la nevera en la cocina y toma algo de alcohol [E]"


func _run_fridge_ambush_sequence() -> void:
	_stage = Stage.FRIDGE_AMBUSH
	prompt_lbl.text = ""
	mission_lbl.text = ""
	AudioManager.play_switch_click()

	# Abrir la puerta de la nevera con animacion + mostrar botella
	alcohol_bottle.visible = true
	fridge_light.light_energy = 2.6
	var door_tw := create_tween()
	door_tw.tween_property(fridge_door, "rotation:y", 1.65, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await _play_line("Tu", "Solo necesito un trago para olvidar esta pesadilla...", false, 2.0)
	if not is_inside_tree():
		return

	# Apagon subito de la casa + aparicion y jumpscare de La Entidad
	AudioManager.play_power_down()
	living_light.light_energy = 0.0
	kitchen_light.light_energy = 0.0
	await get_tree().create_timer(0.45).timeout
	if not is_inside_tree():
		return

	entity_node.visible = true
	entity_node.global_position = camera.global_position + (-head.global_transform.basis.z * 1.45) + Vector3(0, -0.7, 0)
	_jumpscare_timer = 1.45
	AudioManager.play_jumpscare_scream()
	if entity_rig and entity_rig.has_method("trigger_jumpscare"):
		entity_rig.trigger_jumpscare()

	var fov_tw := create_tween()
	fov_tw.tween_property(camera, "fov", 46.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var vhs_mat := vhs_overlay.material as ShaderMaterial
	if vhs_mat:
		vhs_mat.set_shader_parameter("sanity_ratio", 0.0)
		vhs_mat.set_shader_parameter("power_on", 0.0)

	await get_tree().create_timer(1.45).timeout
	if not is_inside_tree():
		return

	# Inconsciencia -> transicion a la habitacion oscura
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


func _finish_intro() -> void:
	GameState.start_new_run(true)
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")
