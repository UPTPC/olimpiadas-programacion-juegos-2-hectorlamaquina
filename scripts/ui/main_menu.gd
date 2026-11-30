extends Node3D
## Menu principal 3D animado: muestra la habitacion oscura con La Entidad sobre la mesa,
## comienza solo con el boton JUGAR y hace zoom cinematografico a la mesa al pulsarlo.

const CAM_WIDE_POS := Vector3(0.45, 1.52, 2.65)
const CAM_WIDE_ROT := Vector3(-0.14, 0.16, 0.0)
const CAM_TABLE_POS := Vector3(0.0, 1.24, 1.02)
const CAM_TABLE_ROT := Vector3(-0.24, 0.0, 0.0)
const CAM_RECORDER_POS := Vector3(2.35, 1.32, -0.18)
const CAM_RECORDER_ROT := Vector3(-0.22, -1.24, 0.0)
const CAM_DOOR_POS := Vector3(0.0, 1.34, 1.85)
const CAM_DOOR_ROT := Vector3(-0.04, PI, 0.0)

@onready var camera: Camera3D = $Camera3D
@onready var overhead_light: SpotLight3D = $Room/OverheadLamp/SpotLight3D
@onready var candle_light: OmniLight3D = $Room/Table/CandleLight
@onready var entity_node: Node3D = $Room/Entity
@onready var entity_rig: Node3D = $Room/Entity/Rig
@onready var door_pivot: Node3D = $Room/DoorPivot

@onready var play_stage: Control = $MenuUI/PlayStage
@onready var play_btn: Button = $MenuUI/PlayStage/VBox/PlayButton

@onready var table_stage: Control = $MenuUI/TableStage
@onready var menu_panel: PanelContainer = $MenuUI/TableStage/MenuPanel
@onready var continue_btn: Button = $MenuUI/TableStage/MenuPanel/VBox/ContinueButton
@onready var new_game_btn: Button = $MenuUI/TableStage/MenuPanel/VBox/NewGameButton
@onready var options_btn: Button = $MenuUI/TableStage/MenuPanel/VBox/OptionsButton
@onready var quit_btn: Button = $MenuUI/TableStage/MenuPanel/VBox/QuitButton
@onready var stats_lbl: Label = $MenuUI/TableStage/MenuPanel/VBox/StatsLabel
@onready var options_panel: PanelContainer = $MenuUI/OptionsPanel
@onready var quit_confirm_panel: PanelContainer = $MenuUI/QuitConfirmPanel
@onready var confirm_quit_btn: Button = $MenuUI/QuitConfirmPanel/VBox/HBox/ConfirmQuitButton
@onready var cancel_quit_btn: Button = $MenuUI/QuitConfirmPanel/VBox/HBox/CancelQuitButton

var _time: float = 0.0
var _zoomed: bool = false
var _zooming: bool = false
var _cam_base_pos: Vector3 = CAM_WIDE_POS
var _cam_base_rot: Vector3 = CAM_WIDE_ROT


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera.position = CAM_WIDE_POS
	camera.rotation = CAM_WIDE_ROT

	if entity_rig and entity_rig.has_method("set_evolution"):
		entity_rig.set_evolution(3)

	play_stage.visible = true
	table_stage.visible = false
	_refresh_continue_button()
	stats_lbl.text = "Fragmentos: %d | Mejor Sello: %d/5 | Partidas: %d" % [
		SaveManager.shards, SaveManager.best_seal, SaveManager.runs_played
	]

	play_btn.pressed.connect(_on_play_pressed)
	continue_btn.pressed.connect(_on_continue_pressed)
	new_game_btn.pressed.connect(_on_new_game_pressed)
	options_btn.pressed.connect(_on_options_pressed)
	options_panel.closed.connect(_on_options_closed)
	quit_btn.pressed.connect(_on_quit_pressed)
	confirm_quit_btn.pressed.connect(func(): get_tree().quit())
	cancel_quit_btn.pressed.connect(_on_cancel_quit)
	if OS.has_feature("web"):
		quit_btn.visible = false

	for b in [play_btn, continue_btn, new_game_btn, options_btn, quit_btn, confirm_quit_btn, cancel_quit_btn]:
		_wire_button_anim(b)

	_pulse_play_button()


func _process(delta: float) -> void:
	_time += delta

	# Parpadeo turbio de la lampara y vela
	var flicker: float = 1.0 if randf() > 0.02 else 0.35
	overhead_light.light_energy = 3.8 * flicker
	overhead_light.rotation.z = sin(_time * 1.3) * 0.045
	candle_light.light_energy = 1.45 + sin(_time * 8.0) * 0.16

	# Respiracion y espasmos sutiles de La Entidad en el fondo
	if entity_node:
		entity_node.position.y = 1.05 + sin(_time * 1.2) * 0.028
		var twitch: float = 0.08 if fmod(_time, 4.7) < 0.09 else 0.0
		entity_node.rotation.y = sin(_time * 0.55) * 0.09 + twitch

	# Balanceo cinematografico suave de camara cuando no esta haciendo zoom
	if not _zooming:
		var sway_amp: float = 0.008 if _zoomed else 0.02
		camera.position = _cam_base_pos + Vector3(sin(_time * 0.7) * sway_amp, cos(_time * 1.1) * sway_amp * 0.6, 0.0)
		camera.rotation = _cam_base_rot + Vector3(sin(_time * 0.9) * 0.006, cos(_time * 0.6) * 0.008, 0.0)


func _on_play_pressed() -> void:
	if _zooming or _zoomed:
		return
	_zooming = true
	AudioManager.play_entity_sting()

	var fade_tw := create_tween()
	fade_tw.tween_property(play_stage, "modulate:a", 0.0, 0.32)
	fade_tw.tween_callback(func(): play_stage.visible = false)

	var cam_tw := create_tween().set_parallel(true)
	cam_tw.tween_property(camera, "position", CAM_TABLE_POS, 1.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	cam_tw.tween_property(camera, "rotation", CAM_TABLE_ROT, 1.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	cam_tw.chain().tween_callback(_on_zoom_finished)


func _on_zoom_finished() -> void:
	_zooming = false
	_zoomed = true
	_cam_base_pos = CAM_TABLE_POS
	_cam_base_rot = CAM_TABLE_ROT

	table_stage.visible = true
	menu_panel.modulate.a = 0.0
	menu_panel.scale = Vector2(0.92, 0.92)
	menu_panel.pivot_offset = menu_panel.size * 0.5

	var tw := create_tween().set_parallel(true)
	tw.tween_property(menu_panel, "modulate:a", 1.0, 0.35)
	tw.tween_property(menu_panel, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var buttons: Array[Button] = [continue_btn, new_game_btn, options_btn, quit_btn]
	for i in range(buttons.size()):
		var btn: Button = buttons[i]
		if not btn.visible:
			continue
		btn.modulate.a = 0.0
		var btw := create_tween()
		btw.tween_interval(0.08 * float(i))
		btw.tween_property(btn, "modulate:a", 1.0, 0.22)


func _pulse_play_button() -> void:
	play_btn.pivot_offset = play_btn.size * 0.5
	var tw := create_tween().set_loops()
	tw.tween_property(play_btn, "scale", Vector2(1.04, 1.04), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(play_btn, "scale", Vector2.ONE, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _wire_button_anim(btn: Button) -> void:
	btn.pivot_offset = btn.custom_minimum_size * 0.5
	btn.mouse_entered.connect(func():
		if btn.disabled:
			return
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)


func _refresh_continue_button() -> void:
	if SaveManager.has_saved_run():
		var run: Dictionary = SaveManager.load_active_run()
		var seal: int = int(run.get("seal_level", 1))
		var score: int = int(run.get("current_score", 0))
		continue_btn.text = "Continuar (Sello %d/5 - %d pts)" % [seal, score]
		continue_btn.disabled = false
	else:
		continue_btn.text = "Continuar (Sin partida guardada)"
		continue_btn.disabled = true


func _on_continue_pressed() -> void:
	AudioManager.play_card_snap()
	if GameState.load_saved_run():
		get_tree().change_scene_to_file("res://scenes/main/main.tscn")


func _on_new_game_pressed() -> void:
	AudioManager.play_card_snap()
	GameState.start_new_run(true)
	get_tree().change_scene_to_file("res://scenes/intro/house_intro.tscn")


func _move_camera_to(pos: Vector3, rot: Vector3, duration: float, on_done: Callable) -> void:
	_zooming = true
	_cam_base_pos = pos
	_cam_base_rot = rot
	var tw := create_tween().set_parallel(true)
	tw.tween_property(camera, "position", pos, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(camera, "rotation", rot, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_callback(func():
		_zooming = false
		on_done.call()
	)


func _on_options_pressed() -> void:
	if _zooming:
		return
	table_stage.visible = false
	AudioManager.play_tape_static()
	_move_camera_to(CAM_RECORDER_POS, CAM_RECORDER_ROT, 0.75, func():
		options_panel.sync_from_save()
		options_panel.visible = true
	)


func _on_options_closed() -> void:
	_move_camera_to(CAM_TABLE_POS, CAM_TABLE_ROT, 0.7, func():
		table_stage.visible = true
	)


func _on_quit_pressed() -> void:
	if _zooming:
		return
	table_stage.visible = false
	AudioManager.play_door_knock()
	_move_camera_to(CAM_DOOR_POS, CAM_DOOR_ROT, 0.85, func():
		AudioManager.play_entity_sting()
		if door_pivot:
			var dtw := create_tween()
			dtw.tween_property(door_pivot, "rotation:y", -0.92, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		quit_confirm_panel.visible = true
	)


func _on_cancel_quit() -> void:
	if _zooming:
		return
	quit_confirm_panel.visible = false
	AudioManager.play_switch_click()
	if door_pivot:
		var dtw := create_tween()
		dtw.tween_property(door_pivot, "rotation:y", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_move_camera_to(CAM_TABLE_POS, CAM_TABLE_ROT, 0.75, func():
		table_stage.visible = true
	)
