extends Node
## Gestiona la meta-progresion permanente, configuracion y guardado/autoguardado de partida.

const SAVE_PATH := "user://save_data.json"
const RUN_SAVE_PATH := "user://run_save.json"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]

const UPGRADE_DEFS: Dictionary = {
	"max_soul": {
		"title": "Vaso del Alma",
		"desc": "+25 Vida maxima al iniciar partida.",
		"max_level": 2,
		"costs": [25, 55],
	},
	"max_sanity": {
		"title": "Mente Templada",
		"desc": "+15 Cordura maxima por nivel.",
		"max_level": 3,
		"costs": [20, 40, 70],
	},
	"starter_cards": {
		"title": "Grimorio Inicial",
		"desc": "+1 Carta de Pacto extra al iniciar partida.",
		"max_level": 2,
		"costs": [30, 65],
	},
	"starter_relic": {
		"title": "Favor Oculto",
		"desc": "Inicias con 1 Reliquia aleatoria adicional.",
		"max_level": 1,
		"costs": [50],
	},
	"battery_cap": {
		"title": "Bateria Reforzada",
		"desc": "La linterna dura +35% por nivel.",
		"max_level": 2,
		"costs": [20, 45],
	},
	"gold_luck": {
		"title": "Toque Dorado",
		"desc": "Un dado inicial comienza con una cara GOLD extra.",
		"max_level": 1,
		"costs": [45],
	},
}

var shards: int = 0
var best_seal: int = 1
var runs_played: int = 0
var runs_won: int = 0
var tutorial_completed: bool = false
var upgrades: Dictionary = {
	"max_soul": 0,
	"max_sanity": 0,
	"starter_cards": 0,
	"starter_relic": 0,
	"battery_cap": 0,
	"gold_luck": 0,
}

# Configuracion persistente
var resolution_index: int = 0
var fullscreen: bool = false
var graphics_quality: int = 2 # 0=Bajo, 1=Medio, 2=Alto
var language: String = "es"
var master_volume: float = 0.85
var mouse_sensitivity: float = 1.0


func _ready() -> void:
	load_data()
	apply_settings()


func apply_settings() -> void:
	# Volumen maestro
	var bus_idx: int = AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		if master_volume <= 0.01:
			AudioServer.set_bus_mute(bus_idx, true)
		else:
			AudioServer.set_bus_mute(bus_idx, false)
			AudioServer.set_bus_volume_db(bus_idx, linear_to_db(master_volume))

	# Idioma
	TranslationServer.set_locale(language)

	# Ventana y resolucion (solo escritorio, no headless/web)
	if not DisplayServer.get_name().contains("headless") and not OS.has_feature("web"):
		if fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var res: Vector2i = RESOLUTIONS[clamp(resolution_index, 0, RESOLUTIONS.size() - 1)]
			DisplayServer.window_set_size(res)

	# Calidad grafica en el viewport principal
	var vp := get_viewport()
	if vp:
		match graphics_quality:
			0:
				vp.msaa_3d = Viewport.MSAA_DISABLED
			1:
				vp.msaa_3d = Viewport.MSAA_2X
			_:
				vp.msaa_3d = Viewport.MSAA_4X


func get_upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func get_upgrade_cost(id: String) -> int:
	if not UPGRADE_DEFS.has(id):
		return -1
	var def: Dictionary = UPGRADE_DEFS[id]
	var lvl: int = get_upgrade_level(id)
	var costs: Array = def["costs"]
	if lvl >= int(def["max_level"]) or lvl >= costs.size():
		return -1
	return int(costs[lvl])


func can_buy_upgrade(id: String) -> bool:
	var cost: int = get_upgrade_cost(id)
	return cost > 0 and shards >= cost


func buy_upgrade(id: String) -> bool:
	if not can_buy_upgrade(id):
		return false
	var cost: int = get_upgrade_cost(id)
	shards -= cost
	upgrades[id] = get_upgrade_level(id) + 1
	save_data()
	return true


func add_shards(amount: int) -> void:
	if amount <= 0:
		return
	shards += amount
	save_data()


func record_run_end(seal_reached: int, won: bool) -> void:
	runs_played += 1
	if won:
		runs_won += 1
	if seal_reached > best_seal:
		best_seal = seal_reached
	clear_active_run()
	save_data()


func has_saved_run() -> bool:
	return FileAccess.file_exists(RUN_SAVE_PATH)


func save_active_run(run_data: Dictionary) -> void:
	var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(run_data, "\t"))
		file.close()


func load_active_run() -> Dictionary:
	if not FileAccess.file_exists(RUN_SAVE_PATH):
		return {}
	var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}


func clear_active_run() -> void:
	if FileAccess.file_exists(RUN_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_SAVE_PATH))


func save_data() -> void:
	var payload: Dictionary = {
		"shards": shards,
		"best_seal": best_seal,
		"runs_played": runs_played,
		"runs_won": runs_won,
		"tutorial_completed": tutorial_completed,
		"upgrades": upgrades,
		"settings": {
			"resolution_index": resolution_index,
			"fullscreen": fullscreen,
			"graphics_quality": graphics_quality,
			"language": language,
			"master_volume": master_volume,
			"mouse_sensitivity": mouse_sensitivity,
		},
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload, "\t"))
		file.close()


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed
	shards = int(data.get("shards", 0))
	best_seal = int(data.get("best_seal", 1))
	runs_played = int(data.get("runs_played", 0))
	runs_won = int(data.get("runs_won", 0))
	tutorial_completed = bool(data.get("tutorial_completed", false))

	var saved_upg: Variant = data.get("upgrades", {})
	if saved_upg is Dictionary:
		for key in upgrades.keys():
			if (saved_upg as Dictionary).has(key):
				upgrades[key] = int((saved_upg as Dictionary)[key])

	var saved_set: Variant = data.get("settings", {})
	if saved_set is Dictionary:
		var s: Dictionary = saved_set
		resolution_index = int(s.get("resolution_index", 0))
		fullscreen = bool(s.get("fullscreen", false))
		graphics_quality = int(s.get("graphics_quality", 2))
		language = String(s.get("language", "es"))
		master_volume = float(s.get("master_volume", 0.85))
		mouse_sensitivity = float(s.get("mouse_sensitivity", 1.0))
