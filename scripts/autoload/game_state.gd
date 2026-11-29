extends Node
## Estado global de la partida, progresion de Sellos, dados modificables,
## cartas de pacto y eventos de terror en la habitacion.

enum PlayMode { SEATED, STANDING, GAME_OVER }

var play_mode: PlayMode = PlayMode.SEATED

var seal_level: int = 1
var target_score: int = 35
var current_score: int = 0
var turns_left: int = 4

var soul: int = 3
var max_soul: int = 3
var sanity: int = 100
var max_sanity: int = 100
var shards: int = 0

var power_on: bool = true
var door_knocking: bool = false
var door_threat: float = 0.0
var drawer_has_loot: bool = false
var flashlight_on: bool = false

var dice_pool: Array[Array] = []
var current_roll: Array = []
var hand_cards: Array[CardData] = []
var active_relics: Array[RelicData] = []
var has_rolled_this_turn: bool = false

var _event_cooldown: float = 14.0


func _ready() -> void:
	start_new_run()


func _process(delta: float) -> void:
	if play_mode == PlayMode.GAME_OVER:
		return

	if not power_on:
		sanity = max(0, int(sanity - delta * 2.2))
		if sanity <= 0:
			_trigger_sanity_collapse()

	if door_knocking:
		door_threat = min(100.0, door_threat + delta * 6.5)
		GameEvents.door_threat_changed.emit(door_threat)
		if door_threat >= 100.0:
			door_knocking = false
			door_threat = 0.0
			damage_soul(1, "La cosa detras de la puerta entro en la habitacion.")
			return

	_event_cooldown -= delta
	if _event_cooldown <= 0.0:
		_event_cooldown = randf_range(16.0, 26.0)
		_trigger_random_room_event()


func start_new_run() -> void:
	play_mode = PlayMode.SEATED
	seal_level = 1
	target_score = 35
	current_score = 0
	turns_left = 4
	soul = 3
	max_soul = 3
	sanity = 100
	max_sanity = 100
	power_on = true
	door_knocking = false
	door_threat = 0.0
	drawer_has_loot = true
	flashlight_on = false
	has_rolled_this_turn = false
	_event_cooldown = 14.0

	dice_pool = CardLibrary.create_starter_dice()
	active_relics = [CardLibrary.create_starter_relic()]
	hand_cards = CardLibrary.draw_random_cards(3)
	current_roll.clear()

	GameEvents.mode_changed.emit(true)
	GameEvents.power_state_changed.emit(true)
	GameEvents.round_started.emit(seal_level, target_score)
	_emit_stats()


func set_seated(seated: bool) -> void:
	if play_mode == PlayMode.GAME_OVER:
		return
	play_mode = PlayMode.SEATED if seated else PlayMode.STANDING
	GameEvents.mode_changed.emit(seated)


func roll_all_dice() -> Array:
	if play_mode == PlayMode.GAME_OVER or turns_left <= 0:
		return []
	current_roll.clear()
	for die_faces in dice_pool:
		var picked: DiceFaceData = die_faces[randi() % die_faces.size()]
		current_roll.append(picked)
	has_rolled_this_turn = true
	AudioManager.play_dice_roll()
	GameEvents.dice_rolled.emit(current_roll)
	return current_roll


func reroll_die(index: int) -> bool:
	if index < 0 or index >= dice_pool.size() or not has_rolled_this_turn:
		return false
	if sanity < 12:
		return false
	change_sanity(-12)
	var die_faces: Array = dice_pool[index]
	current_roll[index] = die_faces[randi() % die_faces.size()]
	AudioManager.play_dice_roll()
	GameEvents.dice_rolled.emit(current_roll)
	return true


func play_card(card_index: int) -> bool:
	if card_index < 0 or card_index >= hand_cards.size():
		return false
	if not has_rolled_this_turn:
		return false
	var card: CardData = hand_cards[card_index]
	if sanity < card.cost_sanity:
		return false

	change_sanity(-card.cost_sanity)
	hand_cards.remove_at(card_index)

	var resolution: Dictionary = TableResolver.resolve_card_on_roll(card, current_roll, active_relics)
	var gained: int = resolution["points"]
	var log_lines: Array[String] = resolution["log"]

	match card.effect_type:
		"UPGRADE_DIE":
			_carve_random_die_face("CURSED", 2, 0.20, log_lines, "Un dado fue tallado: +2 permanente y CURSED.")
		"CARVE_GOLD":
			_carve_random_die_face("GOLD", 1, 0.20, log_lines, "Una cara brilla en oro: +1 valor y GOLD (+0.2x).")
		"CARVE_BLOOD":
			_carve_random_die_face("BLOOD", 0, 0.35, log_lines, "Una cara sangra: marcada como BLOOD (+0.35x).")
		"CARVE_ECHO":
			_carve_random_die_face("ECHO", 0, 0.50, log_lines, "Una cara resuena: marcada como ECHO (+0.5x).")
		"HEAL_SANITY":
			change_sanity(22)
			log_lines.append("Recuperas +22 de cordura.")
		"MIRROR_LOWEST":
			if current_roll.size() > 0:
				var min_idx: int = 0
				var max_face: DiceFaceData = current_roll[0]
				for idx in range(current_roll.size()):
					var f: DiceFaceData = current_roll[idx]
					if f.value < (current_roll[min_idx] as DiceFaceData).value:
						min_idx = idx
					if f.value > max_face.value:
						max_face = f
				var cloned := DiceFaceData.new()
				cloned.value = max_face.value
				cloned.tag = (current_roll[min_idx] as DiceFaceData).tag
				cloned.multiplier_bonus = (current_roll[min_idx] as DiceFaceData).multiplier_bonus
				current_roll[min_idx] = cloned
				log_lines.append("Espejo: Dado %d igualado a %d!" % [min_idx + 1, max_face.value])
				GameEvents.dice_rolled.emit(current_roll)
		"SHARD_SIPHON":
			shards += 3
			log_lines.append("Robaste +3 Fragmentos de la mesa.")
			_emit_stats()
		"EXTRA_TURN":
			turns_left += 1
			log_lines.append("Ganas +1 Turno en este Sello.")
			_emit_stats()

	current_score += gained
	AudioManager.play_card_snap()
	GameEvents.card_played.emit(card, log_lines)
	GameEvents.score_updated.emit(current_score, target_score)
	_check_round_progress()
	return true


func _carve_random_die_face(new_tag: String, add_val: int, add_mult: float, log_lines: Array[String], msg: String) -> void:
	if dice_pool.is_empty():
		return
	var target_die: Array = dice_pool[randi() % dice_pool.size()]
	var face: DiceFaceData = target_die[randi() % target_die.size()]
	face.value += add_val
	face.tag = new_tag
	face.multiplier_bonus += add_mult
	log_lines.append(msg)


func cash_in_roll() -> void:
	if not has_rolled_this_turn or play_mode == PlayMode.GAME_OVER:
		return
	var resolution: Dictionary = TableResolver.resolve_base_roll(current_roll, active_relics)
	var gained: int = resolution["points"]
	var bonus_shards: int = resolution.get("shards", 0)
	var log_lines: Array[String] = resolution["log"]

	current_score += gained
	shards += bonus_shards
	turns_left -= 1
	has_rolled_this_turn = false
	current_roll.clear()

	if hand_cards.size() < 4:
		hand_cards.append_array(CardLibrary.draw_random_cards(1))

	GameEvents.combo_logged.emit(log_lines)
	GameEvents.score_updated.emit(current_score, target_score)
	_emit_stats()
	_check_round_progress()


func _check_round_progress() -> void:
	if current_score >= target_score:
		_advance_seal()
	elif turns_left <= 0:
		damage_soul(1, "No alcanzaste la cuota del Sello a tiempo.")
		if play_mode != PlayMode.GAME_OVER:
			turns_left = 4
			current_score = 0
			has_rolled_this_turn = false
			current_roll.clear()
			GameEvents.round_started.emit(seal_level, target_score)
			_emit_stats()


func _advance_seal() -> void:
	shards += seal_level * 10
	seal_level += 1
	if seal_level > 5:
		play_mode = PlayMode.GAME_OVER
		GameEvents.game_over.emit(true, "Rompiste los 5 Sellos y escapaste de La Mesa.", seal_level - 1, shards)
		return

	target_score = int(round(target_score * 1.65)) + 15
	current_score = 0
	turns_left = 4
	has_rolled_this_turn = false
	current_roll.clear()
	drawer_has_loot = true
	change_sanity(15)

	if seal_level % 2 == 0:
		var owned_ids: Array[String] = []
		for r in active_relics:
			owned_ids.append(r.id)
		active_relics.append(CardLibrary.create_random_relic(owned_ids))

	hand_cards.append_array(CardLibrary.draw_random_cards(1))
	AudioManager.play_entity_sting()
	GameEvents.round_started.emit(seal_level, target_score)
	_emit_stats()


func resolve_fuse_box() -> void:
	if power_on:
		return
	power_on = true
	change_sanity(10)
	AudioManager.play_switch_click()
	GameEvents.power_state_changed.emit(true)
	GameEvents.room_event_resolved.emit("FUSE", "Energia restaurada. +10 Cordura.")


func resolve_door_check() -> void:
	if not door_knocking:
		return
	door_knocking = false
	door_threat = 0.0
	AudioManager.play_switch_click()
	GameEvents.door_threat_changed.emit(0.0)
	GameEvents.room_event_resolved.emit("DOOR", "Aseguraste el cerrojo. La presencia retrocedio.")


func search_drawer() -> String:
	if not drawer_has_loot:
		return "El cajon esta vacio... por ahora."
	drawer_has_loot = false
	if hand_cards.size() < 5:
		var bonus_card: CardData = CardLibrary.draw_random_cards(1)[0]
		hand_cards.append(bonus_card)
		AudioManager.play_card_snap()
		return "Encontraste una carta oculta: %s" % bonus_card.title
	change_sanity(15)
	return "Encontraste una bateria para tu mente. +15 Cordura."


func change_sanity(delta_val: int) -> void:
	sanity = clamp(sanity + delta_val, 0, max_sanity)
	_emit_stats()


func damage_soul(amount: int, reason: String) -> void:
	soul = max(0, soul - amount)
	AudioManager.play_entity_sting()
	_emit_stats()
	if soul <= 0:
		play_mode = PlayMode.GAME_OVER
		shards += seal_level * 5
		GameEvents.game_over.emit(false, reason, seal_level, shards)


func _trigger_sanity_collapse() -> void:
	sanity = 45
	damage_soul(1, "Tu cordura se hizo pedazos en la oscuridad.")


func _trigger_random_room_event() -> void:
	var roll: int = randi() % 2
	if roll == 0 and power_on:
		power_on = false
		AudioManager.play_power_down()
		GameEvents.power_state_changed.emit(false)
		GameEvents.room_event_triggered.emit("FUSE", "Se corto la luz. Levantate (Espacio) y repara los fusibles!")
	elif not door_knocking:
		door_knocking = true
		door_threat = 15.0
		AudioManager.play_door_knock()
		GameEvents.door_threat_changed.emit(door_threat)
		GameEvents.room_event_triggered.emit("DOOR", "Alguien golpea la puerta detras de ti. Ve a asegurarla!")


func _emit_stats() -> void:
	GameEvents.stats_updated.emit(soul, max_soul, sanity, max_sanity, turns_left)
