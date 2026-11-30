extends Control
## Menu principal previo al inicio de la partida: Continuar, Juego Nuevo, Opciones y Salir.

@onready var continue_btn: Button = $CenterBox/MenuPanel/VBox/ContinueButton
@onready var new_game_btn: Button = $CenterBox/MenuPanel/VBox/NewGameButton
@onready var options_btn: Button = $CenterBox/MenuPanel/VBox/OptionsButton
@onready var quit_btn: Button = $CenterBox/MenuPanel/VBox/QuitButton
@onready var stats_lbl: Label = $CenterBox/MenuPanel/VBox/StatsLabel
@onready var options_panel: PanelContainer = $OptionsPanel


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_continue_button()
	stats_lbl.text = "Fragmentos: %d | Mejor Sello: %d/5 | Partidas: %d" % [
		SaveManager.shards, SaveManager.best_seal, SaveManager.runs_played
	]

	continue_btn.pressed.connect(_on_continue_pressed)
	new_game_btn.pressed.connect(_on_new_game_pressed)
	options_btn.pressed.connect(func():
		options_panel.sync_from_save()
		options_panel.visible = true
	)
	quit_btn.pressed.connect(func(): get_tree().quit())
	if OS.has_feature("web"):
		quit_btn.visible = false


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
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")
