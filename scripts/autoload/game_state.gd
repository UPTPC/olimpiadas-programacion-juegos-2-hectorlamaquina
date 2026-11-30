extends Node
## Estado global de la partida, progresion de Sellos, maldiciones,
## dados modificables, cartas de pacto y eventos de terror en la habitacion.

enum PlayMode { SEATED, STANDING, GAME_OVER }

const SEAL_TARGETS: Dictionary = {
	1: 60,
	2: 115,
	3: 190,
	4: 300,
	5: 460,
}

const SEAL_CURSES: Dictionary = {
	1: {"id": "NONE", "title": "El Despertar", "desc": "Sin maldicion adicional."},
	2: {"id": "EXPENSIVE_REROLL", "title": "Ojos en la Nuca", "desc": "Re-tirar un dado cuesta 16 Cordura."},
	3: {"id": "DRY_INK", "title": "Tinta Seca", "desc": "Cada carta jugada cuesta +3 Cordura extra."},
	4: {"id": "HEAVY_ONES", "title": "Huesos Pesados", "desc": "Cada 1 en los dados resta -2 pts base."},
	5: {"id": "FINAL_PACT", "title": "El Pacto Final", "desc": "Cartas +4 Cordura y sabotajes frecuentes."},
}

var play_mode: PlayMode = PlayMode.SEATED

var seal_level: int = 1
var seal_curse_id: String = "NONE"
var seal_curse_title: String = "El Despertar"
var seal_curse_desc: String = "Sin maldicion adicional."

var target_score: int = 60
var current_score: int = 0
var turns_left: int = 4

var soul: int = 100
var max_soul: int = 100
var sanity: int = 100
var max_sanity: int = 100
var run_shards_earned: int = 0
var tutorial_active: bool = false

var power_on: bool = true
var door_knocking: bool = false
var door_threat: float = 0.0
var corner_shadow_active: bool = false
var drawer_has_loot: bool = false
var recorder_available: bool = true
var recorder_buff_active: bool = false

var flashlight_on: bool = false
var flashlight_battery: float = 100.0
var max_flashlight_battery: float = 100.0

var dice_pool: Array[Array] = []
var current_roll: Array = []
var hand_cards: Array[CardData] = []
var active_relics: Array[RelicData] = []
var has_rolled_this_turn: bool = false

var _event_cooldown: float = 24.0
var _battery_emit_accum: float = 0.0
var _shadow_dmg_accum: float = 0.0


func _ready() -> void:
	play_mode = PlayMode.GAME_OVER


func _process(delta: float) -> void:
	if play_mode == PlayMode.GAME_OVER:
		return

	if not tutorial_active:
		if not power_on:
			sanity = max(0, int(sanity - delta * 1.1))
			if sanity <= 0:
				_trigger_sanity_collapse()

		if corner_shadow_active:
			_shadow_dmg_accum += delta * 2.0
			if _shadow_dmg_accum >= 1.0:
				var tick: int = int(_shadow_dmg_accum)
				_shadow_dmg_accum -= float(tick)
				_apply_passive_health_loss(tick, "La sombra de la esquina consumio tu vida.")

	if play_mode == PlayMode.STANDING and flashlight_on:
		flashlight_battery = max(0.0, flashlight_battery - delta * 4.0)
		if flashlight_battery <= 0.0:
			flashlight_on = false
			AudioManager.play_switch_click()
			GameEvents.flashlight_changed.emit(false, 0.0)
	elif play_mode == PlayMode.SEATED and power_on and flashlight_battery < max_flashlight_battery:
		flashlight_battery = min(max_flashlight_battery, flashlight_battery + delta * 10.0)

	_battery_emit_accum += delta
	if _battery_emit_accum >= 0.25:
		_battery_emit_accum = 0.0
		GameEvents.flashlight_changed.emit(flashlight_on, get_battery_percent())

	if not tutorial_active:
		if door_knocking:
			door_threat = min(100.0, door_threat + delta * 3.2)
			GameEvents.door_threat_changed.emit(door_threat)
			if door_threat >= 100.0:
				door_knocking = false
				door_threat = 0.0
				damage_soul(35, "La cosa detras de la puerta entro en la habitacion.")
				return

		_event_cooldown -= delta
		if _event_cooldown <= 0.0:
			_event_cooldown = randf_range(18.0, 26.0) if seal_curse_id == "FINAL_PACT" else randf_range(26.0, 38.0)
			_trigger_random_room_event()


func start_new_run(force_tutorial: bool = false) -> void:
	if force_tutorial:
		SaveManager.tutorial_completed = false
		SaveManager.clear_active_run()
		SaveManager.save_data()
	play_mode = PlayMode.SEATED
	seal_level = 1
	_apply_seal_curse(1)
	target_score = int(SEAL_TARGETS[1])
	current_score = 0
	turns_left = 4
	run_shards_earned = 0
	_shadow_dmg_accum = 0.0

	max_soul = 100 + SaveManager.get_upgrade_level("max_soul") * 25
	soul = max_soul
	max_sanity = 100 + SaveManager.get_upgrade_level("max_sanity") * 15
	sanity = max_sanity

	max_flashlight_battery = 100.0 * (1.0 + 0.35 * float(SaveManager.get_upgrade_level("battery_cap")))
	flashlight_battery = max_flashlight_battery
	flashlight_on = false

	power_on = true
	door_knocking = false
	door_threat = 0.0
	corner_shadow_active = false
	drawer_has_loot = true
	recorder_available = true
	recorder_buff_active = false
	has_rolled_this_turn = false
	_event_cooldown = 24.0

	dice_pool = CardLibrary.create_starter_dice()
	if SaveManager.get_upgrade_level("gold_luck") > 0 and dice_pool.size() > 1:
		var bonus_face: DiceFaceData = dice_pool[1][2]
		bonus_face.tag = "GOLD"
		bonus_face.multiplier_bonus += 0.15

	active_relics = [CardLibrary.create_starter_relic()]
	if SaveManager.get_upgrade_level("starter_relic") > 0:
		active_relics.append(CardLibrary.create_random_relic(["cracked_lens"]))

	var start_cards: int = 4 + SaveManager.get_upgrade_level("starter_cards")
	hand_cards = CardLibrary.draw_random_cards(start_cards)
	current_roll.clear()

	GameEvents.mode_changed.emit(true)
	GameEvents.power_state_changed.emit(true)
	GameEvents.corner_shadow_changed.emit(false)
	GameEvents.flashlight_changed.emit(false, get_battery_percent())
	GameEvents.shards_changed.emit(SaveManager.shards)
	GameEvents.round_started.emit(seal_level, target_score)
	_emit_stats()
	_emit_seal_dialogue(1)


func get_battery_percent() -> float:
	if max_flashlight_battery <= 0.0:
		return 0.0
	return clamp((flashlight_battery / max_flashlight_battery) * 100.0, 0.0, 100.0)


func toggle_flashlight() -> bool:
	if not flashlight_on and flashlight_battery <= 1.0:
		return false
	flashlight_on = not flashlight_on
	AudioManager.play_switch_click()
	GameEvents.flashlight_changed.emit(flashlight_on, get_battery_percent())
	return flashlight_on


func get_reroll_cost() -> int:
	return 16 if seal_curse_id == "EXPENSIVE_REROLL" else 12


func get_card_cost(card: CardData) -> int:
	var extra: int = 0
	if seal_curse_id == "DRY_INK":
		extra = 3
	elif seal_curse_id == "FINAL_PACT":
		extra = 4
	return card.cost_sanity + extra


func set_seated(seated: bool) -> void:
	if play_mode == PlayMode.GAME_OVER:
		return
	play_mode = PlayMode.SEATED if seated else PlayMode.STANDING
	if seated and flashlight_on:
		flashlight_on = false
		GameEvents.flashlight_changed.emit(false, get_battery_percent())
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
	var cost: int = get_reroll_cost()
	if sanity < cost:
		return false
	change_sanity(-cost)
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
	var cost: int = get_card_cost(card)
	if sanity < cost:
		return false

	change_sanity(-cost)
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
			_grant_shards(3)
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

	recorder_buff_active = false
	current_score += gained
	_grant_shards(bonus_shards)
	turns_left -= 1
	has_rolled_this_turn = false
	current_roll.clear()

	if hand_cards.size() < 5:
		hand_cards.append_array(CardLibrary.draw_random_cards(1))

	GameEvents.combo_logged.emit(log_lines)
	GameEvents.score_updated.emit(current_score, target_score)
	_emit_stats()
	if gained >= 40 and current_score < target_score:
		GameEvents.dialogue_requested.emit("La Entidad", "Hmm... hueso y sangre bien mezclados. Veamos cuanto dura tu suerte.", true)
	_check_round_progress()
	if play_mode != PlayMode.GAME_OVER:
		save_run()


func _check_round_progress() -> void:
	if current_score >= target_score:
		_advance_seal()
	elif turns_left <= 0:
		damage_soul(35, "No alcanzaste la cuota del Sello a tiempo.")
		if play_mode != PlayMode.GAME_OVER:
			turns_left = 4
			current_score = 0
			has_rolled_this_turn = false
			current_roll.clear()
			GameEvents.dialogue_requested.emit("Tu", "Maldita sea... falle la cuota. Siento que me arranca algo por dentro.", false)
			GameEvents.round_started.emit(seal_level, target_score)
			_emit_stats()


func _advance_seal() -> void:
	_grant_shards(seal_level * 10)
	seal_level += 1
	if seal_level > 5:
		play_mode = PlayMode.GAME_OVER
		SaveManager.record_run_end(5, true)
		GameEvents.game_over.emit(true, "Rompiste los 5 Sellos y escapaste de La Mesa.", 5, run_shards_earned)
		return

	_apply_seal_curse(seal_level)
	target_score = int(SEAL_TARGETS.get(seal_level, 460))
	current_score = 0
	turns_left = 4
	has_rolled_this_turn = false
	current_roll.clear()
	drawer_has_loot = true
	recorder_available = true
	change_sanity(25)

	if seal_level % 2 == 0:
		var owned_ids: Array[String] = []
		for r in active_relics:
			owned_ids.append(r.id)
		active_relics.append(CardLibrary.create_random_relic(owned_ids))

	hand_cards.append_array(CardLibrary.draw_random_cards(1))
	AudioManager.play_entity_sting()
	GameEvents.round_started.emit(seal_level, target_score)
	_emit_stats()
	_emit_seal_dialogue(seal_level)
	save_run()


func _apply_seal_curse(level: int) -> void:
	var data: Dictionary = SEAL_CURSES.get(level, SEAL_CURSES[1])
	seal_curse_id = data["id"]
	seal_curse_title = data["title"]
	seal_curse_desc = data["desc"]
	GameEvents.seal_curse_changed.emit(seal_curse_title, seal_curse_desc)


func resolve_fuse_box() -> void:
	if power_on:
		flashlight_battery = min(max_flashlight_battery, flashlight_battery + 35.0)
		AudioManager.play_switch_click()
		GameEvents.flashlight_changed.emit(flashlight_on, get_battery_percent())
		GameEvents.room_event_resolved.emit("FUSE", "Bateria de linterna recargada.")
		return
	power_on = true
	change_sanity(10)
	flashlight_battery = min(max_flashlight_battery, flashlight_battery + 25.0)
	AudioManager.play_switch_click()
	GameEvents.power_state_changed.emit(true)
	GameEvents.flashlight_changed.emit(flashlight_on, get_battery_percent())
	GameEvents.room_event_resolved.emit("FUSE", "Energia restaurada. +10 Cordura.")


func resolve_door_check() -> void:
	if not door_knocking:
		return
	door_knocking = false
	door_threat = 0.0
	AudioManager.play_switch_click()
	GameEvents.door_threat_changed.emit(0.0)
	GameEvents.room_event_resolved.emit("DOOR", "Aseguraste el cerrojo. La presencia retrocedio.")


func resolve_corner_shadow() -> void:
	if not corner_shadow_active:
		return
	corner_shadow_active = false
	change_sanity(8)
	AudioManager.play_shadow_banish()
	GameEvents.corner_shadow_changed.emit(false)
	GameEvents.room_event_resolved.emit("SHADOW", "La sombra se disipo bajo la luz. +8 Cordura.")


func use_tape_recorder() -> String:
	if not recorder_available:
		return "La grabadora solo emite estatica vacia en este Sello."
	recorder_available = false
	recorder_buff_active = true
	AudioManager.play_tape_static()
	if sanity < 35:
		change_sanity(12)
		return "La cinta te calma: +12 Cordura y +15 pts en tu proximo cobro."
	change_sanity(-10)
	return "La voz en la cinta susurra secretos: -10 Cordura, +15 pts en tu proximo cobro."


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


func _apply_passive_health_loss(amount: int, reason: String) -> void:
	soul = max(0, soul - amount)
	_emit_stats()
	if soul <= 0:
		play_mode = PlayMode.GAME_OVER
		_grant_shards(seal_level * 5)
		SaveManager.record_run_end(seal_level, false)
		GameEvents.game_over.emit(false, reason, seal_level, run_shards_earned)


func damage_soul(amount: int, reason: String) -> void:
	soul = max(0, soul - amount)
	AudioManager.play_entity_sting()
	_emit_stats()
	if soul <= 0:
		play_mode = PlayMode.GAME_OVER
		_grant_shards(seal_level * 5)
		SaveManager.record_run_end(seal_level, false)
		GameEvents.game_over.emit(false, reason, seal_level, run_shards_earned)


func _grant_shards(amount: int) -> void:
	if amount <= 0:
		return
	run_shards_earned += amount
	SaveManager.add_shards(amount)
	GameEvents.shards_changed.emit(SaveManager.shards)


func _trigger_sanity_collapse() -> void:
	sanity = int(float(max_sanity) * 0.60)
	damage_soul(30, "Tu cordura se hizo pedazos en la oscuridad.")


func _trigger_random_room_event() -> void:
	var roll: int = randi() % 3
	if roll == 0 and power_on:
		power_on = false
		AudioManager.play_power_down()
		GameEvents.power_state_changed.emit(false)
		GameEvents.room_event_triggered.emit("FUSE", "Se corto la luz. Levantate (Espacio) y repara los fusibles!")
		GameEvents.dialogue_requested.emit("Tu", "Se fue la luz... Tengo que levantarme y revisar los fusibles.", false)
	elif roll == 1 and not door_knocking:
		door_knocking = true
		door_threat = 15.0
		AudioManager.play_door_knock()
		GameEvents.door_threat_changed.emit(door_threat)
		GameEvents.room_event_triggered.emit("DOOR", "Alguien golpea la puerta detras de ti. Ve a asegurarla!")
		GameEvents.dialogue_requested.emit("La Entidad", "Alguien vino a buscarte... ¿Vas a dejar que entre?", true)
	elif not corner_shadow_active:
		corner_shadow_active = true
		AudioManager.play_entity_sting()
		GameEvents.corner_shadow_changed.emit(true)
		GameEvents.room_event_triggered.emit("SHADOW", "Una sombra acecha en la esquina! Iluminala con tu linterna [F]!")
		GameEvents.dialogue_requested.emit("Tu", "¿Que es esa silueta en la esquina? Necesito mi linterna.", false)


func _emit_seal_dialogue(level: int) -> void:
	match level:
		1:
			GameEvents.dialogue_requested.emit("Tu", "¿Donde estoy...? Esa cosa frente a la mesa no deja de mirarme.", false)
		2:
			GameEvents.dialogue_requested.emit("La Entidad", "Rompiste el primer sello... Ahora mis ojos pesan sobre tu nuca.", true)
		3:
			GameEvents.dialogue_requested.emit("La Entidad", "Tus huesos tiemblan, pero sigues jugando. Dejame mostrarte mi verdadera forma.", true)
		4:
			GameEvents.dialogue_requested.emit("Tu", "Se esta deformando... Cada vez cuesta mas pensar con claridad.", false)
		5:
			GameEvents.dialogue_requested.emit("La Entidad", "Ultimo sello. Si caes aqui, tu nombre se borrara de esta habitacion para siempre.", true)


func _emit_stats() -> void:
	GameEvents.stats_updated.emit(soul, max_soul, sanity, max_sanity, turns_left)


func save_run() -> void:
	if play_mode == PlayMode.GAME_OVER:
		return
	var ser_dice: Array = []
	for die in dice_pool:
		var ser_faces: Array = []
		for f in die:
			var df: DiceFaceData = f
			ser_faces.append({"value": df.value, "mult": df.multiplier_bonus, "tag": df.tag})
		ser_dice.append(ser_faces)

	var ser_cards: Array = []
	for c in hand_cards:
		ser_cards.append({
			"id": c.id,
			"title": c.title,
			"desc": c.description,
			"cost": c.cost_sanity,
			"pts": c.base_points,
			"mult": c.multiplier,
			"type": c.effect_type,
			"col": [c.accent_color.r, c.accent_color.g, c.accent_color.b],
		})

	var ser_relics: Array = []
	for r in active_relics:
		ser_relics.append({
			"id": r.id,
			"title": r.title,
			"desc": r.description,
			"type": r.trigger_type,
			"val": r.bonus_value,
		})

	var payload: Dictionary = {
		"seal_level": seal_level,
		"target_score": target_score,
		"current_score": current_score,
		"turns_left": turns_left,
		"soul": soul,
		"max_soul": max_soul,
		"sanity": sanity,
		"max_sanity": max_sanity,
		"run_shards_earned": run_shards_earned,
		"power_on": power_on,
		"door_knocking": door_knocking,
		"door_threat": door_threat,
		"corner_shadow_active": corner_shadow_active,
		"drawer_has_loot": drawer_has_loot,
		"recorder_available": recorder_available,
		"recorder_buff_active": recorder_buff_active,
		"flashlight_battery": flashlight_battery,
		"max_flashlight_battery": max_flashlight_battery,
		"dice_pool": ser_dice,
		"hand_cards": ser_cards,
		"active_relics": ser_relics,
	}
	SaveManager.save_active_run(payload)


func load_saved_run() -> bool:
	var data: Dictionary = SaveManager.load_active_run()
	if data.is_empty():
		return false

	play_mode = PlayMode.SEATED
	seal_level = int(data.get("seal_level", 1))
	_apply_seal_curse(seal_level)
	target_score = int(data.get("target_score", 60))
	current_score = int(data.get("current_score", 0))
	turns_left = int(data.get("turns_left", 4))
	soul = int(data.get("soul", 100))
	max_soul = int(data.get("max_soul", 100))
	sanity = int(data.get("sanity", 100))
	max_sanity = int(data.get("max_sanity", 100))
	run_shards_earned = int(data.get("run_shards_earned", 0))

	power_on = bool(data.get("power_on", true))
	door_knocking = bool(data.get("door_knocking", false))
	door_threat = float(data.get("door_threat", 0.0))
	corner_shadow_active = bool(data.get("corner_shadow_active", false))
	drawer_has_loot = bool(data.get("drawer_has_loot", true))
	recorder_available = bool(data.get("recorder_available", true))
	recorder_buff_active = bool(data.get("recorder_buff_active", false))
	flashlight_battery = float(data.get("flashlight_battery", 100.0))
	max_flashlight_battery = float(data.get("max_flashlight_battery", 100.0))
	flashlight_on = false
	has_rolled_this_turn = false
	current_roll.clear()

	dice_pool.clear()
	for die_arr in data.get("dice_pool", []):
		var faces: Array = []
		for fd in die_arr:
			var df := DiceFaceData.new()
			df.value = int(fd.get("value", 1))
			df.multiplier_bonus = float(fd.get("mult", 0.0))
			df.tag = String(fd.get("tag", "BONE"))
			faces.append(df)
		dice_pool.append(faces)
	if dice_pool.is_empty():
		dice_pool = CardLibrary.create_starter_dice()

	hand_cards.clear()
	for cd in data.get("hand_cards", []):
		var card := CardData.new()
		card.id = String(cd.get("id", ""))
		card.title = String(cd.get("title", "Carta"))
		card.description = String(cd.get("desc", ""))
		card.cost_sanity = int(cd.get("cost", 10))
		card.base_points = int(cd.get("pts", 5))
		card.multiplier = float(cd.get("mult", 1.0))
		card.effect_type = String(cd.get("type", "SCORE"))
		var col_arr: Array = cd.get("col", [0.75, 0.16, 0.22])
		if col_arr.size() >= 3:
			card.accent_color = Color(float(col_arr[0]), float(col_arr[1]), float(col_arr[2]))
		hand_cards.append(card)

	active_relics.clear()
	for rd in data.get("active_relics", []):
		var relic := RelicData.new()
		relic.id = String(rd.get("id", ""))
		relic.title = String(rd.get("title", "Reliquia"))
		relic.description = String(rd.get("desc", ""))
		relic.trigger_type = String(rd.get("type", "FLAT_BONUS"))
		relic.bonus_value = float(rd.get("val", 5.0))
		active_relics.append(relic)

	GameEvents.mode_changed.emit(true)
	GameEvents.power_state_changed.emit(power_on)
	GameEvents.corner_shadow_changed.emit(corner_shadow_active)
	GameEvents.flashlight_changed.emit(false, get_battery_percent())
	GameEvents.shards_changed.emit(SaveManager.shards)
	GameEvents.round_started.emit(seal_level, target_score)
	GameEvents.score_updated.emit(current_score, target_score)
	_emit_stats()
	return true
