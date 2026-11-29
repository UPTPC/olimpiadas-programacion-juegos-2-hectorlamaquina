extends CanvasLayer
## Interfaz de usuario para el modo Mesa (dados, cartas, sinergias) y modo De Pie (mira e interaccion).

@onready var vhs_overlay: ColorRect = $VHSOverlay
@onready var seal_label: Label = $TopBar/HBox/SealLabel
@onready var score_label: Label = $TopBar/HBox/ScoreLabel
@onready var turns_label: Label = $TopBar/HBox/TurnsLabel
@onready var soul_label: Label = $TopBar/HBox/SoulLabel
@onready var sanity_label: Label = $TopBar/HBox/SanityLabel
@onready var shards_label: Label = $TopBar/HBox/ShardsLabel
@onready var relics_label: Label = $TopBar/RelicsLabel

@onready var alert_label: Label = $AlertBanner
@onready var seated_panel: VBoxContainer = $SeatedPanel
@onready var dice_container: HBoxContainer = $SeatedPanel/DiceRow
@onready var roll_btn: Button = $SeatedPanel/ControlsRow/RollButton
@onready var cash_btn: Button = $SeatedPanel/ControlsRow/CashButton
@onready var stand_btn: Button = $SeatedPanel/ControlsRow/StandButton
@onready var hand_container: HBoxContainer = $SeatedPanel/HandRow
@onready var combo_log_label: Label = $SeatedPanel/ComboLog

@onready var standing_hud: Control = $StandingHUD
@onready var interact_prompt: Label = $StandingHUD/InteractPrompt

@onready var end_screen: PanelContainer = $EndScreen
@onready var end_title: Label = $EndScreen/VBox/EndTitle
@onready var end_reason: Label = $EndScreen/VBox/EndReason
@onready var restart_btn: Button = $EndScreen/VBox/RestartButton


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
	GameEvents.game_over.connect(_on_game_over)

	roll_btn.pressed.connect(_on_roll_pressed)
	cash_btn.pressed.connect(_on_cash_pressed)
	stand_btn.pressed.connect(func(): GameState.set_seated(false))
	restart_btn.pressed.connect(_on_restart_pressed)

	_refresh_all()


func _refresh_all() -> void:
	end_screen.visible = false
	alert_label.text = ""
	_on_mode_changed(GameState.play_mode == GameState.PlayMode.SEATED)
	_on_round_started(GameState.seal_level, GameState.target_score)
	_on_score_updated(GameState.current_score, GameState.target_score)
	_on_stats_updated(GameState.soul, GameState.max_soul, GameState.sanity, GameState.max_sanity, GameState.turns_left)
	_rebuild_dice_ui()
	_rebuild_hand_ui()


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
	shards_label.text = "Fragmentos: %d" % GameState.shards
	var relic_names: Array[String] = []
	for r in GameState.active_relics:
		relic_names.append(r.title)
	relics_label.text = "Reliquias: " + (", ".join(relic_names) if relic_names.size() > 0 else "Ninguna")
	_rebuild_dice_ui()
	_rebuild_hand_ui()


func _on_score_updated(current_score: int, target_score: int) -> void:
	score_label.text = "Puntos: %d / %d" % [current_score, target_score]


func _on_stats_updated(soul: int, max_soul: int, sanity: int, _max_sanity: int, turns_left: int) -> void:
	soul_label.text = "Alma: %d/%d" % [soul, max_soul]
	sanity_label.text = "Cordura: %d%%" % sanity
	turns_label.text = "Turnos: %d" % turns_left
	var mat := vhs_overlay.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("sanity_ratio", float(sanity) / 100.0)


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
	end_screen.visible = true
	end_title.text = "ESCAPASTE DE LA MESA" if won else "LA ENTIDAD TE RECLAMO"
	end_reason.text = "%s\n\nSello alcanzado: %d | Fragmentos: %d" % [reason, seal_reached, shards_earned]


func _on_roll_pressed() -> void:
	GameState.roll_all_dice()
	combo_log_label.text = "Dados lanzados. Haz clic en un dado para re-tirar (-12 Cordura) o juega una Carta."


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
		btn.custom_minimum_size = Vector2(145, 62)
		if GameState.has_rolled_this_turn and i < GameState.current_roll.size():
			var face: DiceFaceData = GameState.current_roll[i]
			var mult_txt := " (+x%.2f)" % face.multiplier_bonus if face.multiplier_bonus > 0.0 else ""
			btn.text = "Dado %d: [%d]\n%s%s" % [i + 1, face.value, face.tag, mult_txt]
			btn.tooltip_text = "Clic para re-tirar este dado (-12 Cordura)"
			btn.pressed.connect(func(): GameState.reroll_die(i))
		else:
			btn.text = "Dado %d\n[ ? ]" % (i + 1)
			btn.disabled = true
		dice_container.add_child(btn)


func _rebuild_hand_ui() -> void:
	for child in hand_container.get_children():
		child.queue_free()

	for i in range(GameState.hand_cards.size()):
		var card: CardData = GameState.hand_cards[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 92)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = "%s (%d Cord.)\n%s" % [card.title, card.cost_sanity, card.description]
		btn.modulate = card.accent_color.lightened(0.35)
		btn.disabled = (not GameState.has_rolled_this_turn) or (GameState.sanity < card.cost_sanity)
		var idx: int = i
		btn.pressed.connect(func(): GameState.play_card(idx))
		hand_container.add_child(btn)
