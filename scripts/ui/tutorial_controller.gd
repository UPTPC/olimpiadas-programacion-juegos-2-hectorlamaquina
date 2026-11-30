extends PanelContainer
## Guia interactiva paso a paso centrada en pantalla para el Sello 1.
## Mientras el tutorial esta activo, el jugador esta seguro contra sabotajes y ataques.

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
		visible = false
		GameState.tutorial_active = true
		get_tree().create_timer(2.1).timeout.connect(func():
			if is_inside_tree() and GameState.seal_level == 1 and not SaveManager.tutorial_completed:
				start_tutorial()
		)
	else:
		visible = false
		GameState.tutorial_active = false


func start_tutorial() -> void:
	_set_step(Step.ROLL_DICE)


func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.038, 0.055, 0.94)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.90, 0.68, 0.28, 0.92)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 19)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.80, 0.36))
	header.add_child(_title_lbl)

	_skip_btn = Button.new()
	_skip_btn.text = "Saltar Tutorial"
	_skip_btn.custom_minimum_size = Vector2(124, 30)
	_skip_btn.pressed.connect(_finish_tutorial)
	header.add_child(_skip_btn)

	_body_lbl = Label.new()
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 15)
	_body_lbl.add_theme_color_override("font_color", Color(0.93, 0.91, 0.89))
	vbox.add_child(_body_lbl)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(footer)

	_next_btn = Button.new()
	_next_btn.text = "Siguiente"
	_next_btn.custom_minimum_size = Vector2(140, 36)
	_next_btn.pressed.connect(_on_next_pressed)
	footer.add_child(_next_btn)


func _set_step(step: Step) -> void:
	_current_step = step
	var active: bool = step != Step.NONE
	visible = active
	GameState.tutorial_active = active

	match step:
		Step.ROLL_DICE:
			_title_lbl.text = "TUTORIAL (1/6) — Bienvenido a La Mesa"
			_body_lbl.text = "Estas a salvo durante el tutorial. Para romper el Sello 1 debes juntar %d puntos antes de quedarte sin turnos.\n\nPaso 1: Haz clic en el boton [Tirar Dados] abajo para lanzar tus 3 dados de hueso." % GameState.target_score
			_next_btn.visible = false
		Step.REROLL_DICE:
			_title_lbl.text = "TUTORIAL (2/6) — Tus Dados y Re-tiradas"
			_body_lbl.text = "¡Perfecto! Cada dado tiene un numero (1-6) y una etiqueta (BONE, GOLD, ECHO, BLOOD, CURSED).\n\nPaso 2: Haz clic en cualquier dado de la bandeja para re-tirarlo (-%d Cordura) si buscas un par o una mejor cara, o pulsa [Siguiente]." % GameState.get_reroll_cost()
			_next_btn.text = "Siguiente"
			_next_btn.visible = true
		Step.PLAY_CARD:
			_title_lbl.text = "TUTORIAL (3/6) — Cartas de Pacto"
			_body_lbl.text = "Abajo tienes tu mano de Cartas de Pacto: multiplican puntos, tallan mejoras permanentes en los dados o recuperan Cordura.\n\nPaso 3: Haz clic en una Carta iluminada para jugarla (cuesta Cordura), o pulsa [Siguiente]."
			_next_btn.text = "Siguiente"
			_next_btn.visible = true
		Step.CASH_IN:
			_title_lbl.text = "TUTORIAL (4/6) — Cobrar tu Tirada"
			_body_lbl.text = "Ahora suma tus puntos del turno.\n\nPaso 4: Pulsa [Cobrar Tirada] abajo. Los pares (+0.35x), trios (+0.85x), caras especiales y Reliquias (como Lente Agrietada x1.5) se multiplican en cascada."
			_next_btn.visible = false
		Step.ROOM_SURVIVAL:
			_title_lbl.text = "TUTORIAL (5/6) — Sobrevive a la Habitacion"
			_body_lbl.text = "Al terminar el tutorial, La Entidad intentara sabotear el cuarto:\n• Apagones -> Fusibles en la pared izquierda [E].\n• Golpes en la puerta -> Cerrojo atras [E].\n• Sombra en la esquina -> Iluminala con la linterna [F] (quita 2 de Vida/s).\n\nPaso 5: Pulsa [Espacio] para levantarte y explorar (o [Siguiente])."
			_next_btn.text = "Siguiente"
			_next_btn.visible = true
		Step.ALTAR_META:
			_title_lbl.text = "TUTORIAL (6/6) — ¡Listo para Jugar!"
			_body_lbl.text = "Supera los 5 Sellos para escapar. Cada Sello superado te da Fragmentos permanentes para mejorar tu Vida (100 base), Cordura y cartas iniciales en el [Altar].\n\nPulsa [Comenzar Partida] para activar los eventos y completar el Sello 1."
			_next_btn.text = "Comenzar Partida"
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
	GameState.tutorial_active = false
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
		GameState.tutorial_active = false
