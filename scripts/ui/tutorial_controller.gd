extends PanelContainer
## Guia interactiva paso a paso para el Sello 1.
## Avanza automaticamente al realizar cada accion o mediante el boton Siguiente.

enum Step {
	NONE,
	ROLL_DICE,
	REROLL_DICE,
	PLAY_CARD,
	CASH_IN,
	ROOM_SURVIVAL,
	ALTAR_META,
}

var _current_step: Step = Step.NONE
var _title_lbl: Label
var _body_lbl: Label
var _next_btn: Button
var _skip_btn: Button


func _ready() -> void:
	_build_ui()
	GameEvents.dice_rolled.connect(_on_dice_rolled)
	GameEvents.card_played.connect(_on_card_played)
	GameEvents.combo_logged.connect(_on_combo_logged)
	GameEvents.mode_changed.connect(_on_mode_changed)
	GameEvents.round_started.connect(_on_round_started)
	GameEvents.game_over.connect(_on_game_over)

	if not SaveManager.tutorial_completed and GameState.seal_level == 1:
		start_tutorial()
	else:
		visible = false


func start_tutorial() -> void:
	_set_step(Step.ROLL_DICE)


func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.04, 0.06, 0.92)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.85, 0.65, 0.25, 0.85)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_right = 6
	style.corner_radius_bottom_left = 6
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 15)
	_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.78, 0.34))
	header.add_child(_title_lbl)

	_skip_btn = Button.new()
	_skip_btn.text = "Saltar"
	_skip_btn.custom_minimum_size = Vector2(68, 26)
	_skip_btn.pressed.connect(_finish_tutorial)
	header.add_child(_skip_btn)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 13)
	_body_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.88))
	vbox.add_child(_body_lbl)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(footer)

	_next_btn = Button.new()
	_next_btn.text = "Siguiente"
	_next_btn.custom_minimum_size = Vector2(110, 30)
	_next_btn.pressed.connect(_on_next_pressed)
	footer.add_child(_next_btn)


func _set_step(step: Step) -> void:
	_current_step = step
	visible = step != Step.NONE
	match step:
		Step.ROLL_DICE:
			_title_lbl.text = "TUTORIAL (1/6) — La Mesa"
			_body_lbl.text = "Estas atrapado frente a La Entidad. Para romper el Sello 1 debes alcanzar %d puntos antes de quedarte sin turnos.\n\n-> Pulsa [Tirar Dados] abajo para lanzar tus 3 dados de hueso." % GameState.target_score
			_next_btn.visible = false
		Step.REROLL_DICE:
			_title_lbl.text = "TUTORIAL (2/6) — Re-tirar Dados"
			_body_lbl.text = "Cada dado muestra su valor (1-6) y su etiqueta (BONE, GOLD, ECHO, BLOOD, CURSED).\n\n-> Haz clic en un dado de la bandeja inferior para re-tirarlo (-%d Cordura) buscando pares o caras especiales, o pulsa [Siguiente]." % GameState.get_reroll_cost()
			_next_btn.text = "Siguiente"
			_next_btn.visible = true
		Step.PLAY_CARD:
			_title_lbl.text = "TUTORIAL (3/6) — Cartas de Pacto"
			_body_lbl.text = "Tus Cartas de Pacto multiplican puntos, tallan mejoras permanentes en los dados o recuperan Cordura.\n\n-> Haz clic en una Carta abajo para jugarla (cuesta Cordura), o pulsa [Siguiente]."
			_next_btn.text = "Siguiente"
			_next_btn.visible = true
		Step.CASH_IN:
			_title_lbl.text = "TUTORIAL (4/6) — Cobrar Sinergias"
			_body_lbl.text = "Cuando termines de preparar tu tirada, pulsa [Cobrar Tirada] abajo.\n\nLos pares (+0.35x), trios (+0.85x), etiquetas y Reliquias (como Lente Agrietada x1.5) se multiplican en cascada."
			_next_btn.visible = false
		Step.ROOM_SURVIVAL:
			_title_lbl.text = "TUTORIAL (5/6) — Vigila la Habitacion"
			_body_lbl.text = "La Entidad sabotea el cuarto: Apagones (Fusibles a la izquierda), Golpes en la Puerta (atras) y Sombras (esquina derecha, usa linterna [F]).\n\n-> Pulsa [Espacio] para levantarte y [E] para interactuar, o pulsa [Siguiente]."
			_next_btn.text = "Siguiente"
			_next_btn.visible = true
		Step.ALTAR_META:
			_title_lbl.text = "TUTORIAL (6/6) — Altar y Sellos"
			_body_lbl.text = "Supera los 5 Sellos (cada uno trae una Maldicion distinta). Los Fragmentos que ganes se guardan para mejorar tu Alma, Cordura y cartas iniciales en el [Altar].\n\n¡Alcanza %d puntos para romper el Sello 1!" % GameState.target_score
			_next_btn.text = "Entendido"
			_next_btn.visible = true


func _on_next_pressed() -> void:
	match _current_step:
		Step.REROLL_DICE:
			_set_step(Step.PLAY_CARD)
		Step.PLAY_CARD:
			_set_step(Step.CASH_IN)
		Step.ROOM_SURVIVAL:
			_set_step(Step.ALTAR_META)
		Step.ALTAR_META:
			_finish_tutorial()


func _finish_tutorial() -> void:
	_current_step = Step.NONE
	visible = false
	SaveManager.tutorial_completed = true
	SaveManager.save_data()


func _on_dice_rolled(_results: Array) -> void:
	if _current_step == Step.ROLL_DICE:
		_set_step(Step.REROLL_DICE)
	elif _current_step == Step.REROLL_DICE:
		_set_step(Step.PLAY_CARD)


func _on_card_played(_card: CardData, _log: Array[String]) -> void:
	if _current_step == Step.PLAY_CARD or _current_step == Step.REROLL_DICE:
		_set_step(Step.CASH_IN)


func _on_combo_logged(_lines: Array[String]) -> void:
	if _current_step == Step.CASH_IN:
		_set_step(Step.ROOM_SURVIVAL)


func _on_mode_changed(is_seated: bool) -> void:
	if not is_seated and _current_step == Step.ROOM_SURVIVAL:
		_set_step(Step.ALTAR_META)


func _on_round_started(seal_level: int, _target: int) -> void:
	if seal_level > 1 and _current_step != Step.NONE:
		_finish_tutorial()


func _on_game_over(_won: bool, _reason: String, _seal: int, _shards: int) -> void:
	if _current_step != Step.NONE:
		_current_step = Step.NONE
		visible = false
