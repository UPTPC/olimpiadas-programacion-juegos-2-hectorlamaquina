extends CanvasLayer
## Interfaz de usuario para el modo Mesa (dados, cartas, sinergias) y modo De Pie (mira e interaccion).

@onready var vhs_overlay: ColorRect = $VHSOverlay
@onready var seal_label: Label = $TopBarPanel/TopBar/HBox/SealLabel
@onready var score_label: Label = $TopBarPanel/TopBar/HBox/ScoreBox/ScoreLabel
@onready var score_bar: ProgressBar = $TopBarPanel/TopBar/HBox/ScoreBox/ScoreBar
@onready var turns_label: Label = $TopBarPanel/TopBar/HBox/TurnsLabel
@onready var soul_label: Label = $TopBarPanel/TopBar/HBox/SoulBox/SoulLabel
@onready var soul_bar: ProgressBar = $TopBarPanel/TopBar/HBox/SoulBox/SoulBar
@onready var sanity_label: Label = $TopBarPanel/TopBar/HBox/SanityBox/SanityLabel
@onready var sanity_bar: ProgressBar = $TopBarPanel/TopBar/HBox/SanityBox/SanityBar
@onready var shards_label: Label = $TopBarPanel/TopBar/HBox/ShardsLabel
@onready var altar_open_btn: Button = $TopBarPanel/TopBar/HBox/AltarOpenButton
@onready var tutorial_open_btn: Button = $TopBarPanel/TopBar/HBox/TutorialOpenButton
@onready var menu_open_btn: Button = $TopBarPanel/TopBar/HBox/MenuOpenButton
@onready var tutorial_panel: PanelContainer = $TutorialPanel
@onready var relics_label: Label = $TopBarPanel/TopBar/InfoRow/RelicsLabel
@onready var curse_label: Label = $TopBarPanel/TopBar/InfoRow/CurseLabel

@onready var alert_label: Label = $AlertBanner
@onready var seated_panel: VBoxContainer = $SeatedPanel
@onready var dice_container: HBoxContainer = $SeatedPanel/DiceRow
@onready var roll_btn: Button = $SeatedPanel/ControlsRow/RollButton
@onready var cash_btn: Button = $SeatedPanel/ControlsRow/CashButton
@onready var stand_btn: Button = $SeatedPanel/ControlsRow/StandButton
@onready var hand_container: HBoxContainer = $SeatedPanel/HandRow
@onready var combo_log_label: Label = $SeatedPanel/LogPanel/ComboLog

@onready var standing_hud: Control = $StandingHUD
@onready var interact_prompt: Label = $StandingHUD/InteractPrompt
@onready var battery_label: Label = $StandingHUD/BatteryLabel

@onready var death_blackout: ColorRect = $DeathBlackout
@onready var top_eyelid: ColorRect = $TopEyelid
@onready var bottom_eyelid: ColorRect = $BottomEyelid
@onready var top_bar_panel: PanelContainer = $TopBarPanel
@onready var end_screen: PanelContainer = $EndScreen
@onready var end_title: Label = $EndScreen/VBox/EndTitle
@onready var end_reason: Label = $EndScreen/VBox/EndReason
@onready var restart_btn: Button = $EndScreen/VBox/RestartButton
@onready var end_altar_btn: Button = $EndScreen/VBox/EndAltarButton
@onready var end_menu_btn: Button = $EndScreen/VBox/EndMenuButton

@onready var altar_panel: PanelContainer = $AltarPanel
@onready var altar_stats_label: Label = $AltarPanel/VBox/AltarStats
@onready var altar_list: VBoxContainer = $AltarPanel/VBox/Scroll/AltarList
@onready var close_altar_btn: Button = $AltarPanel/VBox/CloseAltarButton

@onready var pause_panel: PanelContainer = $PausePanel
@onready var resume_btn: Button = $PausePanel/VBox/ResumeButton
@onready var save_btn: Button = $PausePanel/VBox/SaveButton
@onready var pause_options_btn: Button = $PausePanel/VBox/PauseOptionsButton
@onready var main_menu_btn: Button = $PausePanel/VBox/MainMenuButton
@onready var pause_status_lbl: Label = $PausePanel/VBox/PauseStatusLabel
@onready var options_panel: PanelContainer = $OptionsPanel

const PactCardScript := preload("res://scripts/ui/pact_card.gd")

const WHISPERS: Array[String] = [
	"No mires detras de ti...",
	"Tira otra vez...",
	"La puerta no resistira...",
	"Tu cordura me pertenece...",
	"No te levantes de la mesa...",
	"El Sello exige sangre...",
	"Escuchas eso en la oscuridad?",
]

var _whisper_timer: float = 2.0
var _is_playing_card: bool = false


func _ready() -> void:
	GameEvents.mode_changed.connect(_on_mode_changed)
	GameEvents.round_started.connect(_on_round_started)
	GameEvents.score_updated.connect(_on_score_updated)
	GameEvents.stats_updated.connect(_on_stats_updated)
	GameEvents.dice_rolled.connect(_on_dice_rolled)
	GameEvents.card_played.connect(_on_card_played)
	GameEvents.combo_logged.connect(_on_combo_logged)
	GameEvents.room_event_triggered.connect(_on_room_event_triggered)
	GameEvents.room_event_resolved.connect(_on_room_event_resolved)
	GameEvents.power_state_changed.connect(_on_power_state_changed)
	GameEvents.flashlight_changed.connect(_on_flashlight_changed)
	GameEvents.seal_curse_changed.connect(_on_seal_curse_changed)
	GameEvents.shards_changed.connect(_on_shards_changed)
	GameEvents.game_over.connect(_on_game_over)

	roll_btn.pressed.connect(_on_roll_pressed)
	cash_btn.pressed.connect(_on_cash_pressed)
	stand_btn.pressed.connect(func(): GameState.set_seated(false))
	restart_btn.pressed.connect(_on_restart_pressed)
	altar_open_btn.pressed.connect(_open_altar)
	tutorial_open_btn.pressed.connect(func(): tutorial_panel.start_tutorial())
	menu_open_btn.pressed.connect(_toggle_pause)
	end_altar_btn.pressed.connect(_open_altar)
	end_menu_btn.pressed.connect(_go_to_main_menu)
	close_altar_btn.pressed.connect(func(): altar_panel.visible = false)

	resume_btn.pressed.connect(_toggle_pause)
	save_btn.pressed.connect(_on_manual_save)
	pause_options_btn.pressed.connect(func():
		options_panel.sync_from_save()
		options_panel.visible = true
	)
	main_menu_btn.pressed.connect(_go_to_main_menu)

	_refresh_all()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if options_panel.visible:
			options_panel.visible = false
			return
		if GameState.play_mode != GameState.PlayMode.GAME_OVER:
			_toggle_pause()


func _toggle_pause() -> void:
	var pausing: bool = not pause_panel.visible
	pause_panel.visible = pausing
	pause_status_lbl.text = ""
	get_tree().paused = pausing
	if pausing:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		options_panel.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if GameState.play_mode == GameState.PlayMode.SEATED else Input.MOUSE_MODE_CAPTURED


func _on_manual_save() -> void:
	GameState.save_run()
	AudioManager.play_card_snap()
	pause_status_lbl.text = "¡Partida guardada!"


func _go_to_main_menu() -> void:
	if GameState.play_mode != GameState.PlayMode.GAME_OVER:
		GameState.save_run()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _process(delta: float) -> void:
	if GameState.play_mode == GameState.PlayMode.GAME_OVER:
		return
	if GameState.sanity < 40:
		_whisper_timer -= delta
		if _whisper_timer <= 0.0:
			var intensity: float = clamp(float(40 - GameState.sanity) / 40.0, 0.1, 1.0)
			_whisper_timer = lerpf(3.2, 1.1, intensity)
			_spawn_whisper(intensity)


func _refresh_all() -> void:
	death_blackout.visible = false
	top_eyelid.visible = false
	bottom_eyelid.visible = false
	end_screen.visible = false
	altar_panel.visible = false
	alert_label.text = ""
	_on_mode_changed(GameState.play_mode == GameState.PlayMode.SEATED)
	_on_round_started(GameState.seal_level, GameState.target_score)
	_on_score_updated(GameState.current_score, GameState.target_score)
	_on_stats_updated(GameState.soul, GameState.max_soul, GameState.sanity, GameState.max_sanity, GameState.turns_left)
	_on_seal_curse_changed(GameState.seal_curse_title, GameState.seal_curse_desc)
	_on_flashlight_changed(GameState.flashlight_on, GameState.get_battery_percent())
	_rebuild_dice_ui()
	_rebuild_hand_ui()


func play_wake_up_animation() -> void:
	top_eyelid.visible = true
	bottom_eyelid.visible = true
	top_eyelid.anchor_bottom = 0.5
	bottom_eyelid.anchor_top = 0.5
	top_bar_panel.modulate.a = 0.0
	seated_panel.modulate.a = 0.0

	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(top_eyelid, "anchor_bottom", 0.34, 0.50).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(bottom_eyelid, "anchor_top", 0.66, 0.50).set_trans(Tween.TRANS_SINE)
	tw.tween_property(top_eyelid, "anchor_bottom", 0.50, 0.18)
	tw.parallel().tween_property(bottom_eyelid, "anchor_top", 0.50, 0.18)
	tw.tween_property(top_eyelid, "anchor_bottom", 0.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(bottom_eyelid, "anchor_top", 1.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		top_eyelid.visible = false
		bottom_eyelid.visible = false
	)
	tw.tween_property(top_bar_panel, "modulate:a", 1.0, 0.4)
	tw.parallel().tween_property(seated_panel, "modulate:a", 1.0, 0.4)


func set_interact_prompt(text: String) -> void:
	interact_prompt.text = text


func _on_mode_changed(is_seated: bool) -> void:
	if GameState.play_mode == GameState.PlayMode.GAME_OVER:
		return
	seated_panel.visible = is_seated
	standing_hud.visible = not is_seated
	if is_seated:
		_rebuild_hand_ui()
		_rebuild_dice_ui()


func _on_round_started(seal_level: int, target_score: int) -> void:
	seal_label.text = "Sello %d/5" % seal_level
	score_label.text = "Puntos: 0 / %d" % target_score
	score_bar.max_value = float(max(1, target_score))
	score_bar.value = 0.0
	shards_label.text = "Fragmentos: %d" % SaveManager.shards
	var relic_names: Array[String] = []
	for r in GameState.active_relics:
		relic_names.append(r.title)
	relics_label.text = "Reliquias: " + (", ".join(relic_names) if relic_names.size() > 0 else "Ninguna")
	_rebuild_dice_ui()
	_rebuild_hand_ui()


func _on_score_updated(current_score: int, target_score: int) -> void:
	score_label.text = "Puntos: %d / %d" % [current_score, target_score]
	score_bar.max_value = float(max(1, target_score))
	score_bar.value = float(min(current_score, target_score))


func _on_stats_updated(soul: int, max_soul: int, sanity: int, max_sanity_val: int, turns_left: int) -> void:
	soul_label.text = "Vida: %d/%d" % [soul, max_soul]
	soul_bar.max_value = float(max(1, max_soul))
	soul_bar.value = float(soul)

	sanity_label.text = "Cordura: %d/%d" % [sanity, max_sanity_val]
	sanity_bar.max_value = float(max(1, max_sanity_val))
	sanity_bar.value = float(sanity)

	var ratio: float = clamp(float(sanity) / float(max(1, max_sanity_val)), 0.0, 1.0)
	var fill_style := sanity_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill_style:
		if ratio > 0.55:
			fill_style.bg_color = Color(0.28, 0.74, 0.86, 0.95)
		elif ratio > 0.3:
			fill_style.bg_color = Color(0.88, 0.62, 0.22, 0.95)
		else:
			fill_style.bg_color = Color(0.9, 0.2, 0.24, 0.95)

	turns_label.text = "Turnos: %d" % turns_left
	var mat := vhs_overlay.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("sanity_ratio", ratio)


func _on_flashlight_changed(is_on: bool, battery_pct: float) -> void:
	if battery_label:
		var state_txt: String = "ENCENDIDA" if is_on else "Apagada"
		battery_label.text = "Linterna: %d%% (%s)" % [int(round(battery_pct)), state_txt]


func _on_seal_curse_changed(curse_title: String, curse_desc: String) -> void:
	if curse_label:
		curse_label.text = "Maldicion [%s]: %s" % [curse_title, curse_desc]


func _on_shards_changed(total_shards: int) -> void:
	shards_label.text = "Fragmentos: %d" % total_shards


func _on_power_state_changed(is_on: bool) -> void:
	var mat := vhs_overlay.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("power_on", 1.0 if is_on else 0.0)


func _on_dice_rolled(_results: Array) -> void:
	_rebuild_dice_ui()
	_rebuild_hand_ui()


func _on_card_played(_card: CardData, combo_log: Array[String]) -> void:
	combo_log_label.text = "\n".join(combo_log)
	_rebuild_hand_ui()
	_rebuild_dice_ui()


func _on_combo_logged(lines: Array[String]) -> void:
	combo_log_label.text = "\n".join(lines)
	_rebuild_dice_ui()
	_rebuild_hand_ui()


func _on_room_event_triggered(_event_id: String, description: String) -> void:
	alert_label.text = "⚠ " + description


func _on_room_event_resolved(_event_id: String, reward_text: String) -> void:
	alert_label.text = reward_text
	_rebuild_hand_ui()


func _on_game_over(won: bool, reason: String, seal_reached: int, shards_earned: int) -> void:
	seated_panel.visible = false
	standing_hud.visible = false
	if not won:
		var mat := vhs_overlay.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("sanity_ratio", 0.0)
			mat.set_shader_parameter("power_on", 0.0)
		await get_tree().create_timer(1.45).timeout
		if GameState.play_mode != GameState.PlayMode.GAME_OVER:
			return
		death_blackout.visible = true
	end_screen.visible = true
	end_title.text = "ESCAPASTE DE LA MESA" if won else "HAS MUERTO"
	end_reason.text = "%s\n\nSello alcanzado: %d | Fragmentos: %d" % [reason, seal_reached, shards_earned]


func _on_roll_pressed() -> void:
	GameState.roll_all_dice()
	combo_log_label.text = "Dados lanzados. Clic en un dado para re-tirar (-%d Cordura) o juega una Carta." % GameState.get_reroll_cost()


func _on_cash_pressed() -> void:
	GameState.cash_in_roll()


func _on_restart_pressed() -> void:
	GameState.start_new_run()
	_refresh_all()


func _rebuild_dice_ui() -> void:
	for child in dice_container.get_children():
		child.queue_free()

	roll_btn.disabled = GameState.has_rolled_this_turn or GameState.turns_left <= 0
	cash_btn.disabled = not GameState.has_rolled_this_turn

	for i in range(3):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150, 62)
		if GameState.has_rolled_this_turn and i < GameState.current_roll.size():
			var face: DiceFaceData = GameState.current_roll[i]
			var mult_txt := " (+x%.2f)" % face.multiplier_bonus if face.multiplier_bonus > 0.0 else ""
			btn.text = "Dado %d: [%d]\n%s%s" % [i + 1, face.value, face.tag, mult_txt]
			btn.tooltip_text = "Clic para re-tirar este dado (-%d Cordura)" % GameState.get_reroll_cost()
			btn.modulate = _tag_color(face.tag)
			btn.pressed.connect(func(): GameState.reroll_die(i))
		else:
			btn.text = "Dado %d\n[ ? ]" % (i + 1)
			btn.disabled = true
		dice_container.add_child(btn)


func _tag_color(tag: String) -> Color:
	match tag:
		"ECHO":
			return Color(0.55, 0.92, 1.0)
		"BLOOD":
			return Color(1.0, 0.45, 0.48)
		"CURSED":
			return Color(0.84, 0.58, 1.0)
		"GOLD":
			return Color(1.0, 0.88, 0.45)
		_:
			return Color(0.95, 0.92, 0.86)


func _rebuild_hand_ui() -> void:
	if _is_playing_card:
		return
	for child in hand_container.get_children():
		child.queue_free()

	for i in range(GameState.hand_cards.size()):
		var card: CardData = GameState.hand_cards[i]
		var playable: bool = GameState.has_rolled_this_turn and (GameState.sanity >= GameState.get_card_cost(card))
		var pact_card := PactCardScript.new()
		pact_card.setup(card, i, playable)
		pact_card.card_clicked.connect(_on_pact_card_clicked.bind(pact_card))
		hand_container.add_child(pact_card)
		pact_card.animate_deal(float(i) * 0.06)


func _on_pact_card_clicked(idx: int, card_node: PanelContainer) -> void:
	if _is_playing_card:
		return
	_is_playing_card = true
	card_node.play_and_burn()
	await get_tree().create_timer(0.32).timeout
	_is_playing_card = false
	GameState.play_card(idx)


func _spawn_whisper(intensity: float) -> void:
	var lbl := Label.new()
	lbl.text = WHISPERS[randi() % WHISPERS.size()]
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", randi_range(14, 22))
	lbl.add_theme_color_override("font_color", Color(0.92, 0.18, 0.22, 0.0))
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	lbl.position = Vector2(
		randf_range(60.0, max(120.0, vp_size.x - 320.0)),
		randf_range(95.0, max(160.0, vp_size.y - 290.0))
	)
	add_child(lbl)

	var drift := Vector2(randf_range(-18.0, 18.0), randf_range(-24.0, -8.0))
	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "theme_override_colors/font_color:a", 0.35 + intensity * 0.45, 0.45)
	tw.tween_property(lbl, "position", lbl.position + drift, 1.8)
	tw.chain().tween_property(lbl, "theme_override_colors/font_color:a", 0.0, 0.65)
	tw.chain().tween_callback(lbl.queue_free)


func _open_altar() -> void:
	_rebuild_altar_ui()
	altar_panel.visible = true


func _rebuild_altar_ui() -> void:
	altar_stats_label.text = "Fragmentos: %d | Mejor Sello: %d/5 | Partidas: %d (%d victorias)" % [
		SaveManager.shards, SaveManager.best_seal, SaveManager.runs_played, SaveManager.runs_won
	]
	for child in altar_list.get_children():
		child.queue_free()

	for upg_id in SaveManager.UPGRADE_DEFS.keys():
		var def: Dictionary = SaveManager.UPGRADE_DEFS[upg_id]
		var lvl: int = SaveManager.get_upgrade_level(upg_id)
		var max_lvl: int = int(def["max_level"])
		var cost: int = SaveManager.get_upgrade_cost(upg_id)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		altar_list.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var title_lbl := Label.new()
		title_lbl.text = "%s (Nv. %d/%d)" % [def["title"], lvl, max_lvl]
		title_lbl.add_theme_font_size_override("font_size", 15)
		title_lbl.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62))
		info.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = def["desc"]
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", Color(0.75, 0.74, 0.76))
		info.add_child(desc_lbl)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(150, 38)
		if cost < 0:
			buy_btn.text = "MAX"
			buy_btn.disabled = true
		else:
			buy_btn.text = "Mejorar (%d Frag.)" % cost
			buy_btn.disabled = not SaveManager.can_buy_upgrade(upg_id)
			var target_id: String = upg_id
			buy_btn.pressed.connect(func():
				if SaveManager.buy_upgrade(target_id):
					AudioManager.play_card_snap()
					shards_label.text = "Fragmentos: %d" % SaveManager.shards
					_rebuild_altar_ui()
			)
		row.add_child(buy_btn)
