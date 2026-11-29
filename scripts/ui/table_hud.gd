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
	GameEvents.game_over.connect(_on_game_over)

	roll_btn.pressed.connect(_on_roll_pressed)
	cash_btn.pressed.connect(_on_cash_pressed)
	stand_btn.pressed.connect(func(): GameState.set_seated(false))
	restart_btn.pressed.connect(_on_restart_pressed)

	_refresh_all()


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
		btn.custom_minimum_size = Vector2(150, 62)
		if GameState.has_rolled_this_turn and i < GameState.current_roll.size():
			var face: DiceFaceData = GameState.current_roll[i]
			var mult_txt := " (+x%.2f)" % face.multiplier_bonus if face.multiplier_bonus > 0.0 else ""
			btn.text = "Dado %d: [%d]\n%s%s" % [i + 1, face.value, face.tag, mult_txt]
			btn.tooltip_text = "Clic para re-tirar este dado (-12 Cordura)"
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
		var playable: bool = GameState.has_rolled_this_turn and (GameState.sanity >= card.cost_sanity)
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
