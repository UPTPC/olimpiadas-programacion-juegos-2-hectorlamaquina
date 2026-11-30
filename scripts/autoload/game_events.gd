extends Node
## Event Bus centralizado para desacoplar la logica de mesa, la habitacion 3D,
## la interfaz de usuario y el sistema de audio procedural.

signal mode_changed(is_seated: bool)
signal round_started(seal_level: int, target_score: int)
signal score_updated(current_score: int, target_score: int)
signal stats_updated(soul: int, max_soul: int, sanity: int, max_sanity: int, turns_left: int)
signal dice_rolled(results: Array)
signal card_played(card: CardData, combo_log: Array[String])
signal combo_logged(lines: Array[String])
signal room_event_triggered(event_id: String, description: String)
signal room_event_resolved(event_id: String, reward_text: String)
signal power_state_changed(is_on: bool)
signal door_threat_changed(threat_level: float)
signal flashlight_changed(is_on: bool, battery_pct: float)
signal corner_shadow_changed(active: bool)
signal seal_curse_changed(curse_title: String, curse_desc: String)
signal shards_changed(total_shards: int)
signal dialogue_requested(speaker: String, text: String, is_entity: bool)
signal game_over(won: bool, reason: String, seal_reached: int, shards_earned: int)
