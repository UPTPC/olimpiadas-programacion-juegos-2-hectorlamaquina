extends PanelContainer
## Cuadro de dialogo con efecto maquina de escribir y voz procedural
## para los intercambios entre La Entidad y el Jugador.

var _speaker_lbl: Label
var _text_lbl: Label
var _style: StyleBoxFlat

var _queue: Array[Dictionary] = []
var _active: bool = false
var _full_text: String = ""
var _shown_chars: int = 0
var _char_timer: float = 0.0
var _hold_timer: float = 0.0
var _is_entity: bool = false


func _ready() -> void:
	_build_ui()
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameEvents.dialogue_requested.connect(_on_dialogue_requested)


func _process(delta: float) -> void:
	if not _active:
		if not _queue.is_empty():
			_start_next()
		return

	if _shown_chars < _full_text.length():
		_char_timer += delta
		while _char_timer >= 0.028 and _shown_chars < _full_text.length():
			_char_timer -= 0.028
			_shown_chars += 1
			_text_lbl.text = _full_text.substr(0, _shown_chars)
			if _shown_chars % 3 == 1:
				AudioManager.play_voice_blip(_is_entity)
	else:
		_hold_timer -= delta
		if _hold_timer <= 0.0:
			_active = false
			visible = false


func _on_dialogue_requested(speaker: String, text: String, is_entity: bool) -> void:
	_queue.append({"speaker": speaker, "text": text, "is_entity": is_entity})


func _start_next() -> void:
	var item: Dictionary = _queue.pop_front()
	_is_entity = bool(item["is_entity"])
	_full_text = String(item["text"])
	_shown_chars = 0
	_char_timer = 0.0
	_hold_timer = 3.4

	_speaker_lbl.text = String(item["speaker"]).to_upper()
	if _is_entity:
		_speaker_lbl.add_theme_color_override("font_color", Color(0.96, 0.24, 0.24))
		_style.border_color = Color(0.76, 0.14, 0.16, 0.9)
	else:
		_speaker_lbl.add_theme_color_override("font_color", Color(0.62, 0.84, 0.96))
		_style.border_color = Color(0.35, 0.56, 0.72, 0.85)

	_text_lbl.text = ""
	_active = true
	visible = true


func _build_ui() -> void:
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.03, 0.028, 0.04, 0.88)
	_style.border_width_left = 3
	_style.border_width_top = 1
	_style.border_width_right = 1
	_style.border_width_bottom = 1
	_style.border_color = Color(0.76, 0.14, 0.16, 0.9)
	_style.corner_radius_top_left = 4
	_style.corner_radius_top_right = 4
	_style.corner_radius_bottom_right = 4
	_style.corner_radius_bottom_left = 4
	_style.content_margin_left = 14
	_style.content_margin_right = 14
	_style.content_margin_top = 8
	_style.content_margin_bottom = 8
	add_theme_stylebox_override("panel", _style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_size_override("font_size", 12)
	_speaker_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_speaker_lbl)

	_text_lbl = Label.new()
	_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_lbl.add_theme_font_size_override("font_size", 15)
	_text_lbl.add_theme_color_override("font_color", Color(0.94, 0.92, 0.90))
	_text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_text_lbl)
