class_name CardData
extends Resource
## Define una Carta de Pacto jugable sobre la mesa.

@export var id: String = ""
@export var title: String = "Carta Sin Nombre"
@export var description: String = ""
@export var cost_sanity: int = 10
@export var base_points: int = 0
@export var multiplier: float = 1.0
@export var effect_type: String = "SCORE" # SCORE, MULT_EVEN, UPGRADE_DIE, HEAL_SANITY, ECHO_HIGHEST
@export var accent_color: Color = Color(0.75, 0.16, 0.22)
