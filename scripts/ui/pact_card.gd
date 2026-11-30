class_name PactCard
extends PanelContainer
## Carta de Pacto vertical estilo tarot/roguelite con marco doble ornamentado,
## sello de costo en cordura, arte procedural multicapa y shader de quemado.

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
		var r: float = min(size.x, size.y) * 0.42
		var col: Color = accent.lightened(0.28)
		var dim := Color(col.r, col.g, col.b, 0.22)

		# Marco interno de ilustracion + circulo arcano de fondo
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(0.03, 0.025, 0.035, 0.85), true)
		draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(col.r, col.g, col.b, 0.45), false, 1.2)
		draw_arc(c, r * 0.96, 0.0, TAU, 32, dim, 1.2)
		for k in range(8):
			var ang: float = float(k) * TAU / 8.0
			draw_line(c + Vector2(cos(ang), sin(ang)) * r * 0.72, c + Vector2(cos(ang), sin(ang)) * r * 0.98, dim, 1.0)

		match effect_type:
			"SCORE", "CARVE_BLOOD":
				# Caliz / gota carmesi con brillo
				var pts := PackedVector2Array([
					c + Vector2(0, -r * 0.78),
					c + Vector2(r * 0.55, r * 0.15),
					c + Vector2(0, r * 0.78),
					c + Vector2(-r * 0.55, r * 0.15),
				])
				draw_colored_polygon(pts, col)
				draw_circle(c + Vector2(0, r * 0.22), r * 0.42, col)
				draw_circle(c + Vector2(-r * 0.14, r * 0.1), r * 0.12, Color(1.0, 0.85, 0.85, 0.6))
			"MULT_EVEN", "MULT_ODD":
				# Ojo que todo lo ve con iris y pestañas
				draw_arc(c, r * 0.78, 0.15, PI - 0.15, 24, col, 2.0)
				draw_arc(c, r * 0.78, PI + 0.15, TAU - 0.15, 24, col, 2.0)
				draw_circle(c, r * 0.36, col)
				draw_circle(c, r * 0.16, Color(0.04, 0.02, 0.04))
				draw_circle(c + Vector2(-r * 0.1, -r * 0.1), r * 0.06, Color(1, 1, 1, 0.8))
			"UPGRADE_DIE", "CARVE_GOLD", "CARVE_ECHO":
				# Dado isometrico con puntos grabados
				var hex := PackedVector2Array()
				for i in range(6):
					var ang: float = float(i) * TAU / 6.0 - PI * 0.5
					hex.append(c + Vector2(cos(ang), sin(ang)) * r * 0.76)
				draw_colored_polygon(hex, Color(col.r, col.g, col.b, 0.28))
				draw_polyline(hex + PackedVector2Array([hex[0]]), col, 2.0)
				draw_line(c, hex[0], col, 1.5)
				draw_line(c, hex[2], col, 1.5)
				draw_line(c, hex[4], col, 1.5)
				draw_circle(c + Vector2(0, -r * 0.35), 2.5, col)
				draw_circle(c + Vector2(-r * 0.28, r * 0.2), 2.5, col)
				draw_circle(c + Vector2(r * 0.28, r * 0.2), 2.5, col)
			"HEAL_SANITY":
				# Estrella / llama lucida
				draw_arc(c, r * 0.72, 0.0, TAU, 24, col, 1.8)
				draw_line(c + Vector2(-r * 0.52, 0), c + Vector2(r * 0.52, 0), col, 2.5)
				draw_line(c + Vector2(0, -r * 0.52), c + Vector2(0, r * 0.52), col, 2.5)
				draw_circle(c, r * 0.18, Color(0.85, 1.0, 0.9))
			"PAIR_BOOST", "TRIPLE_JACKPOT", "MIRROR_LOWEST":
				var count: int = 3 if effect_type == "TRIPLE_JACKPOT" else 2
				for k in range(count):
					var ox: float = (float(k) - float(count - 1) * 0.5) * (r * 0.65)
					var dc: Vector2 = c + Vector2(ox, 0)
					var d_pts := PackedVector2Array([
						dc + Vector2(0, -r * 0.55),
						dc + Vector2(r * 0.34, 0),
						dc + Vector2(0, r * 0.55),
						dc + Vector2(-r * 0.34, 0),
					])
					draw_colored_polygon(d_pts, col)
					draw_polyline(d_pts + PackedVector2Array([d_pts[0]]), Color(1, 0.95, 0.85, 0.7), 1.2)
			_:
				# Reloj de arena / espiral arcana
				var top_tri := PackedVector2Array([c + Vector2(-r * 0.48, -r * 0.65), c + Vector2(r * 0.48, -r * 0.65), c])
				var bot_tri := PackedVector2Array([c, c + Vector2(-r * 0.48, r * 0.65), c + Vector2(r * 0.48, r * 0.65)])
				draw_colored_polygon(top_tri, dim)
				draw_colored_polygon(bot_tri, col)
				draw_polyline(top_tri + PackedVector2Array([top_tri[0]]), col, 1.8)
				draw_polyline(bot_tri + PackedVector2Array([bot_tri[0]]), col, 1.8)


func setup(data: CardData, index: int, playable: bool) -> void:
	card_data = data
	card_index = index
	is_playable = playable

	custom_minimum_size = Vector2(138, 186)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if playable else Control.CURSOR_ARROW

	_style_normal = StyleBoxFlat.new()
	_style_normal.bg_color = Color(0.085, 0.068, 0.078, 0.97)
	_style_normal.border_width_left = 2
	_style_normal.border_width_top = 2
	_style_normal.border_width_right = 2
	_style_normal.border_width_bottom = 3
	_style_normal.border_color = data.accent_color.lightened(0.15) if playable else Color(0.30, 0.26, 0.28, 0.65)
	_style_normal.corner_radius_top_left = 8
	_style_normal.corner_radius_top_right = 8
	_style_normal.corner_radius_bottom_left = 8
	_style_normal.corner_radius_bottom_right = 8
	_style_normal.content_margin_left = 8
	_style_normal.content_margin_right = 8
	_style_normal.content_margin_top = 7
	_style_normal.content_margin_bottom = 7
	add_theme_stylebox_override("panel", _style_normal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(header)

	var title_lbl := Label.new()
	title_lbl.text = data.title
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color(0.95, 0.89, 0.78))
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(title_lbl)

	var cost_val: int = GameState.get_card_cost(data)
	var cost_badge := PanelContainer.new()
	cost_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(0.12, 0.24, 0.34, 0.95) if cost_val > 0 else Color(0.14, 0.34, 0.22, 0.95)
	badge_style.corner_radius_top_left = 10
	badge_style.corner_radius_top_right = 10
	badge_style.corner_radius_bottom_left = 10
	badge_style.corner_radius_bottom_right = 10
	badge_style.content_margin_left = 5
	badge_style.content_margin_right = 5
	badge_style.content_margin_top = 1
	badge_style.content_margin_bottom = 1
	cost_badge.add_theme_stylebox_override("panel", badge_style)
	header.add_child(cost_badge)

	var cost_lbl := Label.new()
	cost_lbl.text = "-%d" % cost_val if cost_val > 0 else "0"
	cost_lbl.add_theme_font_size_override("font_size", 11)
	cost_lbl.add_theme_color_override("font_color", Color(0.75, 0.94, 1.0))
	cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_badge.add_child(cost_lbl)

	_emblem = CardEmblem.new()
	_emblem.effect_type = data.effect_type
	_emblem.accent = data.accent_color
	_emblem.custom_minimum_size = Vector2(0, 68)
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_emblem)

	var desc_lbl := Label.new()
	desc_lbl.text = data.description
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.add_theme_font_size_override("font_size", 10)
	desc_lbl.add_theme_color_override("font_color", Color(0.86, 0.84, 0.80) if playable else Color(0.48, 0.46, 0.48))
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(desc_lbl)

	modulate.a = 1.0 if playable else 0.56
	pivot_offset = custom_minimum_size * 0.5

	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func animate_deal(delay: float) -> void:
	modulate.a = 0.0
	scale = Vector2(0.82, 0.82)
	var target_alpha: float = 1.0 if is_playable else 0.56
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
	tw.tween_property(self, "scale", Vector2(1.07, 1.07), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_style_normal.border_color = card_data.accent_color.lightened(0.42)


func _on_mouse_exited() -> void:
	if _is_burning:
		return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_style_normal.border_color = card_data.accent_color.lightened(0.15) if is_playable else Color(0.30, 0.26, 0.28, 0.65)
