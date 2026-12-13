extends RigidBody3D

signal change_crank_progress(progress: float)
signal change_machine_level(level: int)

@export var crank_speed: float = 10.0

var is_cranking: bool = false
var crank_progress: float = 0.0
var machine_level: int = 0
var player: CharacterBody3D

@onready var crank_pivot: Node3D = $CrankSocket/CrankPivot
@onready var hud = $"../HUD"

func crank(delta: float) -> void:
	if machine_level >= player.crank_level:
		change_machine_level.emit(machine_level)
		return
	is_cranking = true
	var crank_rotation = crank_speed * delta
	crank_pivot.rotate_z(-crank_rotation)
	crank_progress += crank_rotation
	change_crank_progress.emit(crank_progress)
	
	machine_level = floor(crank_progress/(2*PI))
	change_machine_level.emit(machine_level)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	change_machine_level.connect(hud.update_needle)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
