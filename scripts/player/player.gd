extends CharacterBody3D

signal e_interact_text(text: String)
signal crank_state_text(state: String)

@export var speed: float = 5.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.002

@onready var head: Node3D = $Head
@onready var interaction_ray: RayCast3D = $Head/InteractionRay
@onready var hold_point: Marker3D = $Head/Camera3D/HoldPoint

var gravity: float = -ProjectSettings.get_setting("physics/3d/default_gravity")
var held_crank: RigidBody3D = null
var target = null

enum CrankState {INITIAL = 0, HELD = 1, ATTACHED = 2}
var crank_state: CrankState = CrankState.INITIAL
var crank_level: int = 0

func get_interact() -> String:
	if target == null:
		return ""
	if target.is_in_group("crank_socket"):
		if crank_state == CrankState.HELD:
			return "ATTACH"
		if crank_state == CrankState.ATTACHED:
			return "DETACH"
	
	if target.is_in_group("interactable"):
		if crank_state == CrankState.INITIAL:
			return "PICK_UP"
		elif crank_state == CrankState.HELD:
			return "FUSE"
		else:
			return "REJECTED"
	
	return ""

func interact(action) -> void:
	print(target)
	match action:
		"ATTACH":
			crank_machine()
		"DETACH":
			crank_machine()
		"PICK_UP":
			pick_up_crank(target)
		"FUSE":
			fuse_crank(target)
		"REJECT":
			emit_signal("e_interact_text", "THE CRANK REJECTS YOU")
	print(action)

func crank_machine() -> void:
	if crank_state == CrankState.ATTACHED:
		pick_up_crank(target.get_node("../Crank"))
		return
	
	var crank := held_crank
	held_crank = null
	crank.reparent(target.get_parent())
	crank.transform = Transform3D.IDENTITY
	crank.position = Vector3.ZERO
	crank.rotation_degrees = Vector3.ZERO
	crank_state = CrankState.ATTACHED
	return
		
func fuse_crank(crank:RigidBody3D) -> void:
	if held_crank != null:
		crank_level += 1
	# implement fuse animation later

func pick_up_crank(crank:RigidBody3D) -> void:
	held_crank = crank
	
	held_crank.freeze = true # stop physics
	held_crank.reparent(hold_point) # Attach to 
	held_crank.transform = Transform3D.IDENTITY # Reset local transformation
	held_crank.position = Vector3.ZERO
	held_crank.rotation_degrees = Vector3.ZERO
	
	crank_state = CrankState.HELD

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

func _process(delta: float) -> void:
	target = interaction_ray.get_collider()
	
	var action = get_interact()
	
	match action:
		"PICK_UP":
			e_interact_text.emit("E - PICK UP CRANK")
		"FUSE":
			e_interact_text.emit("E - FUSE CRANK")
		"ATTACH":
			e_interact_text.emit("E - ATTACH CRANK")
		"DETACH":
			e_interact_text.emit("E - DETACH CRANK")
		"":
			e_interact_text.emit("")
	
	if Input.is_action_just_pressed("interact"):
		interact(action)
