class_name RelicData
extends Resource
## Define una Reliquia pasiva que modifica el calculo de combos en la mesa.

@export var id: String = ""
@export var title: String = "Reliquia"
@export var description: String = ""
@export var trigger_type: String = "FLAT_BONUS" # FLAT_BONUS, PAIR_MULT, LOW_SANITY_POWER
@export var bonus_value: float = 5.0
