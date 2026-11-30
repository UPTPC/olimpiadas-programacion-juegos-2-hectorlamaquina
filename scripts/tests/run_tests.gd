extends Node
## Suite automatizada de pruebas para Don't Leave the Table.
## Ejecutar con:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . scenes/tests/test_runner.tscn

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	print("=== Iniciando pruebas de Don't Leave the Table ===")
	_test_card_library()
	_test_table_resolver()
	_test_save_manager_and_upgrades()
	_test_game_state_flow()
	print("=== Resultado: %d pasadas, %d fallidas ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FALLO: " + label)


func _test_card_library() -> void:
	var dice: Array[Array] = CardLibrary.create_starter_dice()
	_assert(dice.size() == 3, "Deben existir 3 dados iniciales")
	for d in dice:
		_assert(d.size() == 6, "Cada dado inicial debe tener 6 caras")

	var seen_ids: Dictionary = {}
	for _i in range(120):
		var drawn: Array[CardData] = CardLibrary.draw_random_cards(1)
		seen_ids[drawn[0].id] = true
	_assert(seen_ids.size() >= 15, "Catalogo de cartas debe tener >= 15 cartas distintas (vistas: %d)" % seen_ids.size())

	var seen_relics: Dictionary = {}
	for _i in range(80):
		var r: RelicData = CardLibrary.create_random_relic([])
		seen_relics[r.id] = true
	_assert(seen_relics.size() >= 8, "Catalogo de reliquias aleatorias debe tener >= 8 reliquias (vistas: %d)" % seen_relics.size())


func _test_table_resolver() -> void:
	GameState.start_new_run()
	var f1 := DiceFaceData.new()
	f1.value = 4
	f1.tag = "GOLD"
	f1.multiplier_bonus = 0.15

	var f2 := DiceFaceData.new()
	f2.value = 4
	f2.tag = "BONE"

	var f3 := DiceFaceData.new()
	f3.value = 6
	f3.tag = "ECHO"
	f3.multiplier_bonus = 0.50

	var roll: Array = [f1, f2, f3]
	var starter_relic := CardLibrary.create_starter_relic() # PAIR_MULT x1.5
	var relics: Array[RelicData] = [starter_relic]

	var res: Dictionary = TableResolver.resolve_base_roll(roll, relics)
	# Suma: 4 + 4 + 6 + 4(GOLD) + 6(ECHO por par) = 24
	# Mult: (1.0 + 0.15 + 0.50 + 0.35(par)) * 1.5(Lente) = 2.0 * 1.5 = 3.0 -> 72 pts
	_assert(res["points"] == 72, "Resolucion de par + GOLD + ECHO + Lente debe dar 72 pts (dio %d)" % res["points"])

	var pair_card := CardData.new()
	pair_card.id = "pair_harvest"
	pair_card.title = "Cosecha Doble"
	pair_card.base_points = 6
	pair_card.multiplier = 1.4
	pair_card.effect_type = "PAIR_BOOST"
	var card_res: Dictionary = TableResolver.resolve_card_on_roll(pair_card, roll, [])
	_assert(card_res["points"] == 34, "Cosecha Doble con par debe dar 34 pts (dio %d)" % card_res["points"])


func _test_save_manager_and_upgrades() -> void:
	var prev_shards: int = SaveManager.shards
	var prev_lvl: int = SaveManager.get_upgrade_level("max_soul")
	SaveManager.shards = 100
	SaveManager.upgrades["max_soul"] = 0
	_assert(SaveManager.can_buy_upgrade("max_soul"), "Debe poder comprar Vaso del Alma con 100 fragmentos")
	var bought: bool = SaveManager.buy_upgrade("max_soul")
	_assert(bought and SaveManager.get_upgrade_level("max_soul") == 1, "Nivel de Vaso del Alma debe subir a 1")
	_assert(SaveManager.shards == 75, "Fragmentos deben quedar en 75 tras gastar 25")
	SaveManager.shards = prev_shards
	SaveManager.upgrades["max_soul"] = prev_lvl
	SaveManager.save_data()


func _test_game_state_flow() -> void:
	GameState.start_new_run()
	var rolled: Array = GameState.roll_all_dice()
	_assert(rolled.size() == 3, "roll_all_dice debe devolver 3 dados")
	_assert(GameState.has_rolled_this_turn, "has_rolled_this_turn debe ser true tras tirar")
	var rerolled: bool = GameState.reroll_die(0)
	_assert(rerolled, "reroll_die(0) debe funcionar con cordura suficiente")
	GameState.cash_in_roll()
	_assert(not GameState.has_rolled_this_turn, "has_rolled_this_turn debe reiniciarse tras cobrar")

	GameState.corner_shadow_active = true
	GameState.resolve_corner_shadow()
	_assert(not GameState.corner_shadow_active, "resolve_corner_shadow debe desactivar la sombra")
