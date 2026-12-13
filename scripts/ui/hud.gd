extends CanvasLayer

@export var crank_level: int = 0

@onready var crosshair: Label = $UI/Crosshair
@onready var e_interact: Label = $UI/EInteract
@onready var crank_state: Label = $UI/CrankState
@onready var max_lock: Control = $UI/CrankGauge/MaxLock
@onready var needle_pivot: Control = $UI/CrankGauge/NeedlePivot

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _on_player_e_interact_text(text: String) -> void:
	e_interact.text = text

func _on_player_change_crank_state(state: String) -> void:
	crank_state.text = "CRANK: " + state

func _on_player_change_crank_level(level: int) -> void:
	crank_level = level
	var lock = max_lock.get_child(crank_level-1)
	lock.visible = false

func update_needle(level: int) -> void:
	var progress = float(level) / 11.0
	var angle = lerp(deg_to_rad(0), deg_to_rad(195.0), progress)
	needle_pivot.rotation = angle
