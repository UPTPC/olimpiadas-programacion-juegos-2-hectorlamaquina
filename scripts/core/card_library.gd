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
			elif d == 0 and v == 4:
				face.tag = "GOLD"
				face.multiplier_bonus = 0.15
			elif d == 0 and v == 1:
				face.tag = "CURSED"
				face.multiplier_bonus = 0.2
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


static func create_random_relic(exclude_ids: Array[String] = []) -> RelicData:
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
			"desc": "Por debajo de 50% de cordura, tus tiradas multiplican x1.6.",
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
		{
			"id": "gold_tooth",
			"title": "Diente de Oro",
			"desc": "Cada cara GOLD otorga +6 pts y +1 Fragmento al cobrar.",
			"type": "TAG_GOLD_BONUS",
			"val": 6.0,
		},
		{
			"id": "blood_chalice",
			"title": "Caliz de Sangre",
			"desc": "Cada cara BLOOD multiplica x1.35 adicional.",
			"type": "TAG_BLOOD_MULT",
			"val": 1.35,
		},
		{
			"id": "echo_bell",
			"title": "Campana del Eco",
			"desc": "Cada cara ECHO multiplica x1.4 adicional.",
			"type": "TAG_ECHO_MULT",
			"val": 1.4,
		},
		{
			"id": "cursed_monocle",
			"title": "Monoculo Maldito",
			"desc": "Si la suma base de dados es >= 12, multiplica x1.5.",
			"type": "HIGH_SUM_MULT",
			"val": 1.5,
		},
		{
			"id": "bone_crown",
			"title": "Corona de Hueso",
			"desc": "Los trios de dados multiplican x2.2.",
			"type": "TRIPLE_MULT",
			"val": 2.2,
		},
		{
			"id": "velvet_hourglass",
			"title": "Reloj de Ceniza",
			"desc": "Todas tus Cartas de Pacto ganan x1.25 de poder.",
			"type": "CARD_AMP",
			"val": 1.25,
		},
	]
	var filtered: Array[Dictionary] = []
	for c in candidates:
		if not exclude_ids.has(c["id"]):
			filtered.append(c)
	var pool: Array[Dictionary] = filtered if filtered.size() > 0 else candidates
	var pick: Dictionary = pool[randi() % pool.size()]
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
			"id": "odd_ritual",
			"title": "Ritual Impar",
			"desc": "x2.0 si la suma de dados es impar (+6 pts base).",
			"cost": 12,
			"pts": 6,
			"mult": 2.0,
			"type": "MULT_ODD",
			"col": Color(0.45, 0.24, 0.72),
		},
		{
			"id": "bone_carver",
			"title": "Cincel de Hueso",
			"desc": "Talla +2 permanente y marca CURSED en una cara (+8 pts).",
			"cost": 18,
			"pts": 8,
			"mult": 1.0,
			"type": "UPGRADE_DIE",
			"col": Color(0.72, 0.58, 0.24),
		},
		{
			"id": "gold_gilding",
			"title": "Sello Dorado",
			"desc": "Convierte una cara en GOLD (+1 val, +0.2x) y suma +6 pts.",
			"cost": 14,
			"pts": 6,
			"mult": 1.0,
			"type": "CARVE_GOLD",
			"col": Color(0.86, 0.70, 0.18),
		},
		{
			"id": "blood_forging",
			"title": "Forja Carmesi",
			"desc": "Marca una cara como BLOOD (+0.35x) y suma +8 pts.",
			"cost": 16,
			"pts": 8,
			"mult": 1.0,
			"type": "CARVE_BLOOD",
			"col": Color(0.82, 0.12, 0.22),
		},
		{
			"id": "echo_chamber",
			"title": "Camara del Eco",
			"desc": "Marca una cara como ECHO (+0.5x) y suma +5 pts.",
			"cost": 18,
			"pts": 5,
			"mult": 1.0,
			"type": "CARVE_ECHO",
			"col": Color(0.16, 0.62, 0.74),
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
		{
			"id": "pair_harvest",
			"title": "Cosecha Doble",
			"desc": "Si hay par en dados: +24 pts x1.4. Si no, +6 pts.",
			"cost": 14,
			"pts": 6,
			"mult": 1.4,
			"type": "PAIR_BOOST",
			"col": Color(0.68, 0.34, 0.18),
		},
		{
			"id": "triple_omen",
			"title": "Augurio Triple",
			"desc": "Si sacas trio: +55 pts x1.5. Si no, +10 pts.",
			"cost": 16,
			"pts": 10,
			"mult": 1.5,
			"type": "TRIPLE_JACKPOT",
			"col": Color(0.78, 0.22, 0.48),
		},
		{
			"id": "mirror_bones",
			"title": "Espejo de Hueso",
			"desc": "Iguala el dado menor al mayor en esta tirada (+8 pts).",
			"cost": 15,
			"pts": 8,
			"mult": 1.0,
			"type": "MIRROR_LOWEST",
			"col": Color(0.36, 0.58, 0.76),
		},
		{
			"id": "desperate_gambit",
			"title": "Gambito Febril",
			"desc": "+14 pts base; multiplica x2.2 si tu Cordura < 50%.",
			"cost": 10,
			"pts": 14,
			"mult": 2.2,
			"type": "LOW_SANITY_STRIKE",
			"col": Color(0.64, 0.14, 0.36),
		},
		{
			"id": "shard_siphon",
			"title": "Sifon de Fragmentos",
			"desc": "+10 pts inmediatos y roba +3 Fragmentos de la mesa.",
			"cost": 12,
			"pts": 10,
			"mult": 1.0,
			"type": "SHARD_SIPHON",
			"col": Color(0.28, 0.72, 0.68),
		},
		{
			"id": "borrowed_time",
			"title": "Tiempo Prestado",
			"desc": "Ganas +1 Turno en este Sello y +4 pts.",
			"cost": 20,
			"pts": 4,
			"mult": 1.0,
			"type": "EXTRA_TURN",
			"col": Color(0.56, 0.56, 0.24),
		},
		{
			"id": "cursed_cascade",
			"title": "Cascada Maldita",
			"desc": "+10 pts por cada cara especial (ECHO/BLOOD/CURSED/GOLD) activa.",
			"cost": 12,
			"pts": 4,
			"mult": 1.0,
			"type": "CURSED_CASCADE",
			"col": Color(0.52, 0.22, 0.58),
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
