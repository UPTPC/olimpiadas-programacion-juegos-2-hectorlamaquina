extends Node
## Gestiona la meta-progresion permanente y el guardado local en user://save_data.json.

const SAVE_PATH := "user://save_data.json"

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


func _ready() -> void:
	load_data()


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
	save_data()


func save_data() -> void:
	var payload: Dictionary = {
		"shards": shards,
		"best_seal": best_seal,
		"runs_played": runs_played,
		"runs_won": runs_won,
		"tutorial_completed": tutorial_completed,
		"upgrades": upgrades,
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
