class_name TableResolver
extends RefCounted
## Motor puro de resolucion de sinergias entre Dados, Cartas de Pacto y Reliquias.


static func resolve_base_roll(roll: Array, relics: Array[RelicData]) -> Dictionary:
	var log_lines: Array[String] = []
	var base_sum: int = 0
	var total_mult: float = 1.0
	var bonus_shards: int = 0
	var values: Array[int] = []
	var tags: Array[String] = []

	for i in range(roll.size()):
		var face: DiceFaceData = roll[i]
		base_sum += face.value
		values.append(face.value)
		tags.append(face.tag)
		if face.multiplier_bonus > 0.0:
			total_mult += face.multiplier_bonus
			log_lines.append("Dado %d [%d %s] -> +x%.2f" % [i + 1, face.value, face.tag, face.multiplier_bonus])

	var has_pair: bool = _has_duplicate(values)
	var has_triple: bool = _has_triple(values)
	if has_triple:
		total_mult += 0.85
		log_lines.append("Trio macabro! -> +x0.85")
	elif has_pair:
		total_mult += 0.35
		log_lines.append("Par de huesos! -> +x0.35")

	if GameState.seal_curse_id == "HEAVY_ONES":
		var ones: int = 0
		for v in values:
			if v == 1:
				ones += 1
		if ones > 0:
			base_sum = max(0, base_sum - ones * 2)
			log_lines.append("Maldicion (Huesos Pesados): %d unos -> -%d pts" % [ones, ones * 2])

	if GameState.recorder_buff_active:
		base_sum += 15
		log_lines.append("Cinta de Radio -> +15 pts base!")

	# Sinergias intrinsecas por etiqueta de cara
	for i in range(roll.size()):
		var face: DiceFaceData = roll[i]
		match face.tag:
			"GOLD":
				base_sum += 4
				log_lines.append("Cara GOLD (Dado %d) -> +4 pts" % (i + 1))
			"CURSED":
				if GameState.sanity < 60:
					total_mult += 0.30
					log_lines.append("Cara CURSED (Cordura <60%%) -> +x0.30")
			"BLOOD":
				if GameState.soul < GameState.max_soul:
					total_mult += 0.35
					log_lines.append("Cara BLOOD (Alma herida) -> +x0.35")
			"ECHO":
				if has_pair or has_triple:
					base_sum += face.value
					log_lines.append("Cara ECHO repite +%d pts!" % face.value)

	# Reliquias pasivas
	for relic in relics:
		match relic.trigger_type:
			"FLAT_BONUS":
				base_sum += int(relic.bonus_value)
				log_lines.append("%s -> +%d pts" % [relic.title, int(relic.bonus_value)])
			"PAIR_MULT":
				if has_pair:
					total_mult *= relic.bonus_value
					log_lines.append("%s activa x%.2f!" % [relic.title, relic.bonus_value])
			"TRIPLE_MULT":
				if has_triple:
					total_mult *= relic.bonus_value
					log_lines.append("%s activa x%.2f!" % [relic.title, relic.bonus_value])
			"LOW_SANITY_POWER":
				if GameState.sanity < 50:
					total_mult *= relic.bonus_value
					log_lines.append("%s (Cordura baja) -> x%.2f!" % [relic.title, relic.bonus_value])
			"HIGH_SUM_MULT":
				if base_sum >= 12:
					total_mult *= relic.bonus_value
					log_lines.append("%s (Suma >= 12) -> x%.2f!" % [relic.title, relic.bonus_value])
			"TAG_GOLD_BONUS":
				var gold_count: int = _count_tag(tags, "GOLD")
				if gold_count > 0:
					var extra: int = int(relic.bonus_value) * gold_count
					base_sum += extra
					bonus_shards += gold_count
					log_lines.append("%s -> +%d pts y +%d Frag." % [relic.title, extra, gold_count])
			"TAG_BLOOD_MULT":
				var blood_count: int = _count_tag(tags, "BLOOD")
				for _b in range(blood_count):
					total_mult *= relic.bonus_value
					log_lines.append("%s -> x%.2f!" % [relic.title, relic.bonus_value])
			"TAG_ECHO_MULT":
				var echo_count: int = _count_tag(tags, "ECHO")
				for _e in range(echo_count):
					total_mult *= relic.bonus_value
					log_lines.append("%s -> x%.2f!" % [relic.title, relic.bonus_value])

	var final_points: int = int(round(float(base_sum) * total_mult))
	log_lines.append("Total cobrado: %d pts (%d x %.2f)" % [final_points, base_sum, total_mult])
	return {"points": final_points, "log": log_lines, "shards": bonus_shards}


static func resolve_card_on_roll(card: CardData, roll: Array, relics: Array[RelicData]) -> Dictionary:
	var log_lines: Array[String] = []
	var roll_sum: int = 0
	var highest: int = 0
	var values: Array[int] = []
	var special_count: int = 0

	for face in roll:
		var f: DiceFaceData = face
		roll_sum += f.value
		values.append(f.value)
		if f.value > highest:
			highest = f.value
		if f.tag != "BONE":
			special_count += 1

	var has_pair: bool = _has_duplicate(values)
	var has_triple: bool = _has_triple(values)
	var pts: float = float(card.base_points)
	var mult: float = 1.0

	match card.effect_type:
		"SCORE":
			pts += float(roll_sum) * 0.5
			mult = card.multiplier
		"MULT_EVEN":
			if roll_sum % 2 == 0:
				pts += float(roll_sum)
				mult = card.multiplier
				log_lines.append("La suma (%d) es PAR: x%.1f!" % [roll_sum, mult])
			else:
				log_lines.append("La suma (%d) es impar: sin multiplicador." % roll_sum)
		"MULT_ODD":
			if roll_sum % 2 != 0:
				pts += float(roll_sum)
				mult = card.multiplier
				log_lines.append("La suma (%d) es IMPAR: x%.1f!" % [roll_sum, mult])
			else:
				log_lines.append("La suma (%d) es par: sin multiplicador." % roll_sum)
		"ECHO_HIGHEST":
			pts += float(highest * 3)
			log_lines.append("Eco del dado mayor (%d x 3) -> +%d pts" % [highest, highest * 3])
		"PAIR_BOOST":
			if has_pair:
				pts += 18.0
				mult = card.multiplier
				log_lines.append("Par detectado! +18 pts y x%.1f." % mult)
			else:
				log_lines.append("Sin par en mesa: solo base.")
		"TRIPLE_JACKPOT":
			if has_triple:
				pts += 45.0
				mult = card.multiplier
				log_lines.append("TRIO DETECTADO! +45 pts y x%.1f!" % mult)
			else:
				log_lines.append("Sin trio en mesa: solo base.")
		"LOW_SANITY_STRIKE":
			if GameState.sanity < 50:
				mult = card.multiplier
				log_lines.append("Cordura < 50%%: x%.1f!" % mult)
		"CURSED_CASCADE":
			var bonus: int = special_count * 10
			pts += float(bonus)
			log_lines.append("%d caras especiales -> +%d pts" % [special_count, bonus])
		_:
			pass

	for relic in relics:
		if relic.trigger_type == "LOW_SANITY_POWER" and GameState.sanity < 50:
			mult *= 1.25
			log_lines.append("%s potencia la carta x1.25!" % relic.title)
		elif relic.trigger_type == "CARD_AMP":
			mult *= relic.bonus_value
			log_lines.append("%s amplifica la carta x%.2f!" % [relic.title, relic.bonus_value])

	var total: int = int(round(pts * mult))
	log_lines.append("[%s] -> +%d pts inmediatos" % [card.title, total])
	return {"points": total, "log": log_lines}


static func _has_duplicate(values: Array[int]) -> bool:
	var seen: Dictionary = {}
	for v in values:
		if seen.has(v):
			return true
		seen[v] = true
	return false


static func _has_triple(values: Array[int]) -> bool:
	if values.size() < 3:
		return false
	return values[0] == values[1] and values[1] == values[2]


static func _count_tag(tags: Array[String], target: String) -> int:
	var c: int = 0
	for t in tags:
		if t == target:
			c += 1
	return c
