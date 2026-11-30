extends PanelContainer
## Panel reutilizable de Opciones (resolucion, pantalla completa, graficos, idioma, sonido y sensibilidad).

signal closed

@onready var res_option: OptionButton = $VBox/Grid/ResOption
@onready var fullscreen_check: CheckButton = $VBox/Grid/FullscreenCheck
@onready var graphics_option: OptionButton = $VBox/Grid/GraphicsOption
@onready var lang_option: OptionButton = $VBox/Grid/LangOption
@onready var volume_slider: HSlider = $VBox/Grid/VolumeSlider
@onready var volume_val_lbl: Label = $VBox/Grid/VolumeVal
@onready var sens_slider: HSlider = $VBox/Grid/SensSlider
@onready var sens_val_lbl: Label = $VBox/Grid/SensVal
@onready var close_btn: Button = $VBox/CloseButton


func _ready() -> void:
	res_option.clear()
	for r in SaveManager.RESOLUTIONS:
		res_option.add_item("%d x %d" % [r.x, r.y])

	graphics_option.clear()
	graphics_option.add_item("Bajo")
	graphics_option.add_item("Medio")
	graphics_option.add_item("Alto")

	lang_option.clear()
	lang_option.add_item("Español")
	lang_option.add_item("English")

	sync_from_save()

	res_option.item_selected.connect(_on_changed)
	fullscreen_check.toggled.connect(func(_v: bool): _on_changed(0))
	graphics_option.item_selected.connect(_on_changed)
	lang_option.item_selected.connect(_on_changed)
	volume_slider.value_changed.connect(_on_slider_changed)
	sens_slider.value_changed.connect(_on_slider_changed)
	close_btn.pressed.connect(func():
		visible = false
		closed.emit()
	)


func sync_from_save() -> void:
	res_option.selected = clamp(SaveManager.resolution_index, 0, res_option.item_count - 1)
	fullscreen_check.button_pressed = SaveManager.fullscreen
	graphics_option.selected = clamp(SaveManager.graphics_quality, 0, 2)
	lang_option.selected = 0 if SaveManager.language == "es" else 1
	volume_slider.value = SaveManager.master_volume * 100.0
	sens_slider.value = SaveManager.mouse_sensitivity
	_update_labels()


func _on_changed(_idx: int) -> void:
	_apply_and_save()


func _on_slider_changed(_val: float) -> void:
	_update_labels()
	_apply_and_save()


func _update_labels() -> void:
	volume_val_lbl.text = "%d%%" % int(round(volume_slider.value))
	sens_val_lbl.text = "%.2fx" % sens_slider.value


func _apply_and_save() -> void:
	SaveManager.resolution_index = res_option.selected
	SaveManager.fullscreen = fullscreen_check.button_pressed
	SaveManager.graphics_quality = graphics_option.selected
	SaveManager.language = "es" if lang_option.selected == 0 else "en"
	SaveManager.master_volume = volume_slider.value / 100.0
	SaveManager.mouse_sensitivity = sens_slider.value
	SaveManager.apply_settings()
	SaveManager.save_data()
