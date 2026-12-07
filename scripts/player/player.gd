extends CharacterBody3D


@export var speed: float = 5.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.002

@onready var head: Node3D = $Head
@onready var interaction_ray: RayCast3D = $Head/InteractionRay
@onready var hold_point: Marker3D = $Head/Camera3D/HoldPoint

var gravity: float = -ProjectSettings.get_setting("physics/3d/default_gravity")
var held_crank: RigidBody3D = null

func _unhandled_input(event: InputEvent) -> void:
	
	# Body & Head rotation
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-88.0), deg_to_rad(88.0))
	
	# Escape releases mouse
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	#Left-click captures mouse
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func interact() -> void:
	var target = interaction_ray.get_collider()
	if held_crank != null:
		use_crank(target)
		return
	
	if not interaction_ray.is_colliding():
		print("No Target")
		return
	
	print(target)
	if target is RigidBody3D and target.is_in_group("interactable"):
		pick_up_crank(target)

func use_crank(target) -> void:
	var crank := held_crank
	if target != null and target.is_in_group("machine"):
		held_crank = null
		crank.reparent(target.get_node("CrankSocket"))
		crank.transform = Transform3D.IDENTITY
		crank.position = Vector3.ZERO
		crank.rotation_degrees = Vector3.ZERO
		return
	drop_crank(crank)
	
func drop_crank(crank) -> void:
	held_crank = null
	# Move back to Main
	crank.reparent(get_tree().current_scene)
	# Place it in front of Player
	crank.global_position = (hold_point.global_position - hold_point.global_basis.z * 1.0)
	# Restore physics
	crank.freeze = false

func pick_up_crank(crank:RigidBody3D) -> void:
	held_crank = crank
	
	held_crank.freeze = true # stop physics
	held_crank.reparent(hold_point) # Attach to 
	held_crank.transform = Transform3D.IDENTITY # Reset local transformation
	held_crank.position = Vector3.ZERO
	held_crank.rotation_degrees = Vector3.ZERO

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity.y += gravity * delta

	# Handle jump.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# Movement
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	move_and_slide()
	
	if Input.is_action_just_pressed("interact"):
		interact()
