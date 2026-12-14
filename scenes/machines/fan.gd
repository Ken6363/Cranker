extends RigidBody3D

signal change_crank_progress(progress: float)
signal change_machine_level(level: int)

@export var crank_speed: float = 10.0
@export var wind_force: float = 15.0

var is_cranking: bool = false
var crank_progress: float = 0.0
var machine_level: int = 0
var player: CharacterBody3D
var player_in_wind = false

@onready var crank_pivot: Node3D = $CrankSocket/CrankPivot
@onready var hud = $"../HUD"
@onready var wind_area = $WindArea
@onready var wind_particles: GPUParticles3D = $WindParticles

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
	update_wind_visuals()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	change_machine_level.connect(hud.update_needle)

func _physics_process(delta: float) -> void:
	if machine_level <= 0:
		return
	apply_wind(delta)

func apply_wind(delta) -> void:
	player_in_wind = false
	var strength = wind_force * machine_level
	for body in wind_area.get_overlapping_bodies():
		if body == self:
			var direction = -global_basis.z
			body.apply_central_force(direction * strength * 0.1)
		elif body is RigidBody3D:
			var direction = global_basis.z
			body.apply_central_force(direction * strength)
		elif body is CharacterBody3D:
			var direction = global_basis.z
			body.wind_velocity = direction * strength * delta
			player_in_wind = true
	if player_in_wind == false:
		player.wind_velocity = Vector3.ZERO

func update_wind_visuals() -> void:
	wind_particles.emitting = machine_level > 0
	var strength = float(machine_level) / float(player.crank_level)
	wind_particles.amount_ratio = strength
