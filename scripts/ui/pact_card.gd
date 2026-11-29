class_name PactCard
extends PanelContainer
## Carta de Pacto visual 2D con ilustracion vectorial propia,
## animaciones Tween de entrada/hover y shader de quemado/sangrado al jugarse.

signal card_clicked(card_index: int)

const CARD_BURN_SHADER := preload("res://shaders/card_burn.gdshader")

var card_data: CardData
var card_index: int = -1
var is_playable: bool = false
var _is_burning: bool = false
var _style_normal: StyleBoxFlat
var _emblem: Control


class CardEmblem extends Control:
	var effect_type: String = "SCORE"
	var accent: Color = Color.CRIMSON

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = min(size.x, size.y) * 0.36
		var col: Color = accent.lightened(0.25)

		match effect_type:
			"SCORE", "CARVE_BLOOD":
				# Gota de sangre ritual
				var pts := PackedVector2Array([
					c + Vector2(0, -r),
					c + Vector2(r * 0.75, r * 0.2),
					c + Vector2(0, r),
					c + Vector2(-r * 0.75, r * 0.2),
				])
				draw_colored_polygon(pts, col)
				draw_circle(c + Vector2(0, r * 0.28), r * 0.52, col)
			"MULT_EVEN", "MULT_ODD":
				# Ojo oculto
				draw_arc(c, r * 0.9, 0.0, TAU, 24, col, 2.0)
				draw_circle(c, r * 0.35, col)
				draw_circle(c, r * 0.14, Color(0.05, 0.03, 0.05))
			"UPGRADE_DIE", "CARVE_GOLD", "CARVE_ECHO":
				# Dado isometrico / runa
				var hex := PackedVector2Array()
				for i in range(6):
					var ang: float = i * TAU / 6.0 - PI * 0.5
					hex.append(c + Vector2(cos(ang), sin(ang)) * r * 0.9)
				draw_colored_polygon(hex, Color(col.r, col.g, col.b, 0.25))
				draw_polyline(hex + PackedVector2Array([hex[0]]), col, 2.0)
				draw_line(c, hex[0], col, 1.5)
				draw_line(c, hex[2], col, 1.5)
				draw_line(c, hex[4], col, 1.5)
			"HEAL_SANITY":
				# Llama / aliento lucido
				draw_arc(c, r * 0.85, 0.0, TAU, 20, col, 2.0)
				draw_line(c + Vector2(-r * 0.45, 0), c + Vector2(r * 0.45, 0), col, 2.5)
				draw_line(c + Vector2(0, -r * 0.45), c + Vector2(0, r * 0.45), col, 2.5)
			"PAIR_BOOST", "TRIPLE_JACKPOT", "MIRROR_LOWEST":
				# Diamantes gemelos / trio
				var count: int = 3 if effect_type == "TRIPLE_JACKPOT" else 2
				for k in range(count):
					var offset_x: float = (float(k) - float(count - 1) * 0.5) * (r * 0.85)
					var dc: Vector2 = c + Vector2(offset_x, 0)
					var d_pts := PackedVector2Array([
						dc + Vector2(0, -r * 0.6),
						dc + Vector2(r * 0.42, 0),
						dc + Vector2(0, r * 0.6),
						dc + Vector2(-r * 0.42, 0),
					])
					draw_colored_polygon(d_pts, col)
			_:
				# Reloj / espiral arcana
				draw_arc(c, r * 0.85, 0.0, TAU, 24, col, 2.0)
				draw_arc(c, r * 0.45, 0.0, PI * 1.5, 18, col, 2.0)
				draw_circle(c, 3.0, col)


func setup(data: CardData, index: int, playable: bool) -> void:
	card_data = data
	card_index = index
	is_playable = playable

	custom_minimum_size = Vector2(182, 118)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if playable else Control.CURSOR_ARROW

	_style_normal = StyleBoxFlat.new()
	_style_normal.bg_color = Color(0.08, 0.06, 0.08, 0.94)
	_style_normal.border_width_left = 2
	_style_normal.border_width_top = 2
	_style_normal.border_width_right = 2
	_style_normal.border_width_bottom = 2
	_style_normal.border_color = data.accent_color if playable else Color(0.28, 0.24, 0.26, 0.6)
	_style_normal.corner_radius_top_left = 6
	_style_normal.corner_radius_top_right = 6
	_style_normal.corner_radius_bottom_left = 6
	_style_normal.corner_radius_bottom_right = 6
	_style_normal.content_margin_left = 8
	_style_normal.content_margin_right = 8
	_style_normal.content_margin_top = 6
	_style_normal.content_margin_bottom = 6
	add_theme_stylebox_override("panel", _style_normal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(header)

	var title_lbl := Label.new()
	title_lbl.text = data.title
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", data.accent_color.lightened(0.45))
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(title_lbl)

	var cost_lbl := Label.new()
	cost_lbl.text = "-%dC" % data.cost_sanity if data.cost_sanity > 0 else "0C"
	cost_lbl.add_theme_font_size_override("font_size", 11)
	cost_lbl.add_theme_color_override("font_color", Color(0.45, 0.82, 0.92))
	cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(cost_lbl)

	_emblem = CardEmblem.new()
	_emblem.effect_type = data.effect_type
	_emblem.accent = data.accent_color
	_emblem.custom_minimum_size = Vector2(0, 32)
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_emblem)

	var desc_lbl := Label.new()
	desc_lbl.text = data.description
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 10)
	desc_lbl.add_theme_color_override("font_color", Color(0.86, 0.84, 0.82) if playable else Color(0.48, 0.46, 0.48))
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(desc_lbl)

	modulate.a = 1.0 if playable else 0.58
	pivot_offset = custom_minimum_size * 0.5

	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func animate_deal(delay: float) -> void:
	modulate.a = 0.0
	scale = Vector2(0.85, 0.85)
	var target_alpha: float = 1.0 if is_playable else 0.58
	var tw := create_tween().set_parallel(true)
	tw.tween_interval(delay)
	tw.chain().tween_property(self, "modulate:a", target_alpha, 0.22)
	tw.parallel().tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_and_burn() -> void:
	if _is_burning:
		return
	_is_burning = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = CARD_BURN_SHADER
	mat.set_shader_parameter("burn_color", card_data.accent_color.lightened(0.2))
	mat.set_shader_parameter("burn_progress", 0.0)
	material = mat

	var tw := create_tween().set_parallel(true)
	tw.tween_property(mat, "shader_parameter/burn_progress", 1.0, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "scale", Vector2(1.12, 1.12), 0.36)
	tw.chain().tween_callback(queue_free)


func _gui_input(event: InputEvent) -> void:
	if _is_burning or not is_playable:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		card_clicked.emit(card_index)


func _on_mouse_entered() -> void:
	if _is_burning or not is_playable:
		return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.06, 1.06), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_style_normal.border_color = card_data.accent_color.lightened(0.35)


func _on_mouse_exited() -> void:
	if _is_burning:
		return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_style_normal.border_color = card_data.accent_color if is_playable else Color(0.28, 0.24, 0.26, 0.6)
