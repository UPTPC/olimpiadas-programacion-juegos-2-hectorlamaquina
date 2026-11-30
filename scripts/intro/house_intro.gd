extends Node3D
## Prologo jugable en casa amueblada con assets 3D CC0 (Poly Haven):
## Sala + cocina -> Llamada ($1B deuda y divorcio) -> Nevera ->
## Apagon -> La Entidad espera DETRAS de ti -> Al voltearte ataca -> Inconsciencia.

enum Stage {
	PEACEFUL,
	PHONE_RINGING,
	ON_CALL,
	FIND_ALCOHOL,
	POWER_OUT_WAIT_TURN,
	FRIDGE_AMBUSH,
	UNCONSCIOUS,
}

const MOVE_SPEED := 3.6
const MOUSE_SENS := 0.0024

@onready var player: CharacterBody3D = $Player
@onready var head: Node3D = $Player/Head
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var interact_ray: RayCast3D = $Player/Head/Camera3D/InteractRay

@onready var furniture_root: Node3D = $House/Furniture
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
var _phone_base_x: float = -2.1


func _ready() -> void:
	GameState.play_mode = GameState.PlayMode.GAME_OVER
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	skip_btn.pressed.connect(_finish_intro)

	_furnish_house_with_assets()

	var mat := vhs_overlay.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("sanity_ratio", 1.0)
		mat.set_shader_parameter("power_on", 1.0)

	_show_dialogue("Tu", "Por fin una noche tranquila en casa... Solo quiero descansar.", false, 2.2)
	await get_tree().create_timer(2.4).timeout
	if not is_inside_tree() or _stage != Stage.PEACEFUL:
		return
	_start_phone_ringing()


func _furnish_house_with_assets() -> void:
	# Sala: sofa, mesa de centro (con el telefono encima), sillon, estanteria, cuadro, planta, lampara
	_place_asset("res://assets/models/furniture/Sofa_01/Sofa_01.gltf", Vector3(-2.3, 0.0, 2.2), PI, Vector3(2.1, 0.9, 1.0))
	var table_top_y: float = _place_asset("res://assets/models/furniture/CoffeeTable_01/CoffeeTable_01.gltf", Vector3(-2.1, 0.0, 0.3), 0.0, Vector3(1.2, 0.48, 0.7))
	if table_top_y > 0.1:
		phone_node.position = Vector3(-2.1, table_top_y + 0.015, 0.3)
		_phone_base_x = phone_node.position.x
	_place_asset("res://assets/models/furniture/ArmChair_01/ArmChair_01.gltf", Vector3(-4.1, 0.0, 0.4), PI * 0.42, Vector3(0.95, 0.9, 0.95))
	_place_asset("res://assets/models/furniture/Shelf_01/Shelf_01.gltf", Vector3(-4.75, 0.0, -2.5), PI * 0.5, Vector3(1.5, 1.9, 0.45))
	_place_asset("res://assets/models/furniture/nettle_plant/nettle_plant.gltf", Vector3(-4.5, 0.0, 2.8), 0.0, Vector3.ZERO)
	_place_asset("res://assets/models/furniture/fancy_picture_frame_01/fancy_picture_frame_01.gltf", Vector3(-5.25, 1.75, 0.4), PI * 0.5, Vector3.ZERO)
	_place_asset("res://assets/models/furniture/hanging_industrial_lamp/hanging_industrial_lamp.gltf", Vector3(-2.0, 2.55, 0.4), 0.0, Vector3.ZERO)

	# Cocina: gabinetes y planta/lampara
	_place_asset("res://assets/models/furniture/drawer_cabinet/drawer_cabinet.gltf", Vector3(2.8, 0.0, -3.65), 0.0, Vector3(1.8, 0.9, 0.7))
	_place_asset("res://assets/models/furniture/hanging_industrial_lamp/hanging_industrial_lamp.gltf", Vector3(3.3, 2.55, -1.2), 0.0, Vector3.ZERO)


func _place_asset(scene_path: String, pos: Vector3, rot_y: float, col_size: Vector3) -> float:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		return 0.0
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return 0.0
	inst.position = pos
	inst.rotation.y = rot_y
	furniture_root.add_child(inst)

	if col_size != Vector3.ZERO:
		var body := StaticBody3D.new()
		body.position = pos + Vector3(0, col_size.y * 0.5, 0)
		body.rotation.y = rot_y
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = col_size
		cs.shape = box
		body.add_child(cs)
		furniture_root.add_child(body)

	var aabb := _compute_aabb(inst)
	return pos.y + aabb.end.y


func _compute_aabb(node: Node) -> AABB:
	var total := AABB()
	var has_one: bool = false
	if node is MeshInstance3D:
		total = (node as MeshInstance3D).get_aabb()
		has_one = true
	for child in node.get_children():
		var ca: AABB = _compute_aabb(child)
		if ca.size != Vector3.ZERO:
			if not has_one:
				total = ca
				has_one = true
			else:
				total = total.merge(ca)
	return total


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
		phone_node.position.x = _phone_base_x + sin(_time * 48.0) * 0.008
		phone_light.light_energy = 1.6 if fmod(_time, 0.8) < 0.4 else 0.2
		if _ring_timer <= 0.0:
			_ring_timer = 1.8
			AudioManager.play_phone_ring()

	if _stage == Stage.FIND_ALCOHOL:
		_despair_intensity = min(1.0, _despair_intensity + delta * 0.35)
		camera.position.y = sin(_time * 2.8) * 0.015 * _despair_intensity
		camera.rotation.z = sin(_time * 1.4) * 0.018 * _despair_intensity
		living_light.light_energy = lerpf(2.6, 1.0, _despair_intensity)
		kitchen_light.light_energy = lerpf(2.2, 0.85, _despair_intensity)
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
		_run_fridge_power_out_sequence()


func _start_phone_ringing() -> void:
	_stage = Stage.PHONE_RINGING
	_ring_timer = 0.0
	mission_lbl.text = "Mision: Contesta el telefono en la mesa de la sala [E]  (WASD + Mouse)"
	_show_dialogue("Tu", "¿Quien llama a esta hora...?", false, 2.2)


func _run_phone_call_sequence() -> void:
	_stage = Stage.ON_CALL
	prompt_lbl.text = ""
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
	mission_lbl.text = "Mision: Cruza a la cocina y abre la nevera por alcohol [E]"


func _run_fridge_power_out_sequence() -> void:
	_stage = Stage.ON_CALL
	prompt_lbl.text = ""
	mission_lbl.text = ""
	AudioManager.play_switch_click()

	alcohol_bottle.visible = true
	fridge_light.light_energy = 2.6
	var door_tw := create_tween()
	door_tw.tween_property(fridge_door, "rotation:y", 1.65, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await _play_line("Tu", "Solo necesito un trago para olvidar esta pesadilla...", false, 1.9)
	if not is_inside_tree():
		return

	# Se va la luz, pero NO ataca todavia: aparece detras del jugador esperando que se voltee
	AudioManager.play_power_down()
	living_light.light_energy = 0.0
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
	mission_lbl.text = "Se fue la luz... Mira detras de ti."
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


func _finish_intro() -> void:
	GameState.start_new_run(true)
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")
