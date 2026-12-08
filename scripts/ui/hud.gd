extends CanvasLayer

@onready var crosshair: Label = $UI/Crosshair
@onready var e_interact: Label = $UI/EInteract
@onready var crank_state: Label = $UI/CrankState

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _on_player_e_interact_text(text: String) -> void:
	e_interact.text = text

func _on_player_crank_state_text(state: String) -> void:
	crank_state.text = "CRANK: " + state
