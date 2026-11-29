class_name CardLibrary
extends RefCounted
## Catalogo central de Cartas de Pacto, Dados de Hueso y Reliquias.


static func create_starter_dice() -> Array[Array]:
	var pool: Array[Array] = []
	for d in range(3):
		var faces: Array = []
		for v in range(1, 7):
			var face := DiceFaceData.new()
			face.value = v
			if d == 2 and v == 6:
				face.tag = "ECHO"
				face.multiplier_bonus = 0.5
			elif d == 1 and v == 5:
				face.tag = "BLOOD"
				face.multiplier_bonus = 0.25
			else:
				face.tag = "BONE"
			faces.append(face)
		pool.append(faces)
	return pool


static func create_starter_relic() -> RelicData:
	var relic := RelicData.new()
	relic.id = "cracked_lens"
	relic.title = "Lente Agrietada"
	relic.description = "Si sacas un par en los dados, multiplica x1.5."
	relic.trigger_type = "PAIR_MULT"
	relic.bonus_value = 1.5
	return relic


static func create_random_relic() -> RelicData:
	var candidates: Array[Dictionary] = [
		{
			"id": "black_candle",
			"title": "Vela Negra",
			"desc": "+6 puntos base a cada tirada.",
			"type": "FLAT_BONUS",
			"val": 6.0,
		},
		{
			"id": "madness_idol",
			"title": "Idolo del Susurro",
			"desc": "Por debajo de 50 de cordura, tus tiradas multiplican x1.6.",
			"type": "LOW_SANITY_POWER",
			"val": 1.6,
		},
		{
			"id": "twin_skull",
			"title": "Craneo Gemelo",
			"desc": "Los pares multiplican x1.8.",
			"type": "PAIR_MULT",
			"val": 1.8,
		},
	]
	var pick: Dictionary = candidates[randi() % candidates.size()]
	var relic := RelicData.new()
	relic.id = pick["id"]
	relic.title = pick["title"]
	relic.description = pick["desc"]
	relic.trigger_type = pick["type"]
	relic.bonus_value = pick["val"]
	return relic


static func draw_random_cards(count: int) -> Array[CardData]:
	var all_defs: Array[Dictionary] = [
		{
			"id": "blood_pact",
			"title": "Pacto de Sangre",
			"desc": "Suma +10 pts y multiplica x1.5 tu tirada actual.",
			"cost": 15,
			"pts": 10,
			"mult": 1.5,
			"type": "SCORE",
			"col": Color(0.75, 0.14, 0.18),
		},
		{
			"id": "even_curse",
			"title": "Maldicion Par",
			"desc": "x2.0 si la suma de dados es par (+6 pts base).",
			"cost": 12,
			"pts": 6,
			"mult": 2.0,
			"type": "MULT_EVEN",
			"col": Color(0.55, 0.18, 0.68),
		},
		{
			"id": "bone_carver",
			"title": "Cincel de Hueso",
			"desc": "Talla +2 permanente en una cara de tus dados y suma +8 pts.",
			"cost": 18,
			"pts": 8,
			"mult": 1.0,
			"type": "UPGRADE_DIE",
			"col": Color(0.72, 0.58, 0.24),
		},
		{
			"id": "echo_abyss",
			"title": "Eco del Abismo",
			"desc": "Duplica el valor del dado mas alto x3 en puntos inmediatos.",
			"cost": 14,
			"pts": 0,
			"mult": 1.0,
			"type": "ECHO_HIGHEST",
			"col": Color(0.18, 0.54, 0.66),
		},
		{
			"id": "lucid_breath",
			"title": "Aliento Lucido",
			"desc": "Recupera +22 de cordura y suma +5 pts.",
			"cost": 0,
			"pts": 5,
			"mult": 1.0,
			"type": "HEAL_SANITY",
			"col": Color(0.22, 0.62, 0.38),
		},
	]

	var drawn: Array[CardData] = []
	for _i in range(count):
		var def: Dictionary = all_defs[randi() % all_defs.size()]
		var card := CardData.new()
		card.id = def["id"]
		card.title = def["title"]
		card.description = def["desc"]
		card.cost_sanity = def["cost"]
		card.base_points = def["pts"]
		card.multiplier = def["mult"]
		card.effect_type = def["type"]
		card.accent_color = def["col"]
		drawn.append(card)
	return drawn
