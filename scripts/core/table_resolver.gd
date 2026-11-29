class_name TableResolver
extends RefCounted
## Motor puro de resolucion de sinergias entre Dados, Cartas de Pacto y Reliquias.


static func resolve_base_roll(roll: Array, relics: Array[RelicData]) -> Dictionary:
	var log_lines: Array[String] = []
	var base_sum: int = 0
	var total_mult: float = 1.0
	var values: Array[int] = []

	for i in range(roll.size()):
		var face: DiceFaceData = roll[i]
		base_sum += face.value
		values.append(face.value)
		if face.multiplier_bonus > 0.0:
			total_mult += face.multiplier_bonus
			log_lines.append("Dado %d [%d %s] -> +x%.2f" % [i + 1, face.value, face.tag, face.multiplier_bonus])

	var has_pair: bool = _has_duplicate(values)
	if has_pair:
		total_mult += 0.35
		log_lines.append("Par de huesos! -> +x0.35")

	for relic in relics:
		if relic.trigger_type == "FLAT_BONUS":
			base_sum += int(relic.bonus_value)
			log_lines.append("%s -> +%d pts" % [relic.title, int(relic.bonus_value)])
		elif relic.trigger_type == "PAIR_MULT" and has_pair:
			total_mult *= relic.bonus_value
			log_lines.append("%s activa x%.1f!" % [relic.title, relic.bonus_value])
		elif relic.trigger_type == "LOW_SANITY_POWER" and GameState.sanity < 50:
			total_mult *= relic.bonus_value
			log_lines.append("%s (Cordura baja) -> x%.1f!" % [relic.title, relic.bonus_value])

	var final_points: int = int(round(float(base_sum) * total_mult))
	log_lines.append("Total cobrado: %d pts (%d x %.2f)" % [final_points, base_sum, total_mult])
	return {"points": final_points, "log": log_lines}


static func resolve_card_on_roll(card: CardData, roll: Array, relics: Array[RelicData]) -> Dictionary:
	var log_lines: Array[String] = []
	var roll_sum: int = 0
	var highest: int = 0

	for face in roll:
		var f: DiceFaceData = face
		roll_sum += f.value
		if f.value > highest:
			highest = f.value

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
		"ECHO_HIGHEST":
			pts += float(highest * 3)
			log_lines.append("Eco del dado mayor (%d x 3) -> +%d pts" % [highest, highest * 3])
		_:
			pass

	for relic in relics:
		if relic.trigger_type == "LOW_SANITY_POWER" and GameState.sanity < 50:
			mult *= 1.25
			log_lines.append("%s potencia la carta x1.25!" % relic.title)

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
