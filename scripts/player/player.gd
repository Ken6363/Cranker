extends CharacterBody3D

signal e_interact_text(text: String)
signal change_crank_state(state: String)
signal change_crank_level(level: int)
signal change_machine_level(level: int)

@export var speed: float = 5.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.002

@onready var head: Node3D = $Head
@onready var interaction_ray: RayCast3D = $Head/InteractionRay
@onready var hold_point: Marker3D = $Head/Camera3D/HoldPoint
@onready var hud: CanvasLayer = $"../HUD"

var gravity: float = -ProjectSettings.get_setting("physics/3d/default_gravity")
var held_crank: RigidBody3D = null
var attached_crank: RigidBody3D = null
var attached_socket: Marker3D = null
var held_machine: RigidBody3D = null
var attached_machine: RigidBody3D = null
var target = null
var wind_velocity: Vector3 = Vector3.ZERO
var initial_crank = null

enum CrankState {INITIAL = 0, HELD = 1, ATTACHED = 2}
var crank_state: CrankState = CrankState.INITIAL
var crank_level: int = 0
var hold_distance: float = 3.0

const MIN_HOLD_DISTANCE := 1.5
const MAX_HOLD_DISTANCE := 5.0
const GRAB_STIFFNESS := 70.0
const GRAB_DAMPING := 10.0
const MAX_GRAB_FORCE := 300.0
const THROW_FORCE := 5.0

func _ready() -> void:
	change_machine_level.connect(hud.update_needle)

func get_interact() -> String:
	if target == null:
		return ""
	if target.is_in_group("crank_socket"):
		if crank_state == CrankState.HELD:
			return "ATTACH"
		if crank_state == CrankState.ATTACHED and attached_machine == target.get_parent().get_parent():
			return "DETACH"
	
	if target.is_in_group("interactable"):
		if crank_state == CrankState.INITIAL:
			initial_crank = target
			return "PICK_UP"
		elif crank_state == CrankState.HELD:
			return "FUSE"
		else:
			return "REJECTED"
	
	if target.is_in_group("machine"):
		return "GRAB"
	return ""

func interact(action) -> void:
	if held_machine != null:
		release_machine()
	print(target)
	match action:
		"ATTACH":
			crank_attach()
		"DETACH":
			crank_detach()
		"PICK_UP":
			pick_up_crank(target)
			if crank_level == 0:
				crank_level += 1
				change_crank_level.emit(crank_level)
		"FUSE":
			fuse_crank()
		"REJECT":
			e_interact_text.emit("THE CRANK REJECTS YOU")
		"GRAB":
			grab_machine(target)
	print(action)

func crank_attach() -> void:
	attached_crank = held_crank
	attached_socket = target.get_parent()
	attached_machine = attached_socket.get_parent()
	held_crank = null
	
	attached_crank.reparent(target.get_parent().get_node("CrankPivot"))
	attached_crank.transform = Transform3D.IDENTITY
	attached_crank.position = Vector3.ZERO
	attached_crank.rotation_degrees = Vector3.ZERO
	attached_crank.get_node("CollisionShape3D").disabled = true
	crank_state = CrankState.ATTACHED
	change_crank_state.emit("ATTACHED")
	attached_machine.player = self
	attached_machine.crank(0)
	return

func crank_detach() -> void:
	pick_up_crank(initial_crank)
	held_crank.get_node("CollisionShape3D").disabled = false
	attached_machine = null
	change_machine_level.emit(0)
	return
		
func fuse_crank() -> void:
	crank_level += 1
	target.queue_free()
	emit_signal("change_crank_level", crank_level)
	# implement fuse animation later

func pick_up_crank(crank:RigidBody3D) -> void:
	held_crank = crank
	
	held_crank.freeze = true # stop physics
	held_crank.reparent(hold_point) # Attach to 
	held_crank.transform = Transform3D.IDENTITY # Reset local transformation
	held_crank.position = Vector3.ZERO
	held_crank.rotation_degrees = Vector3.ZERO
	
	crank_state = CrankState.HELD
	emit_signal("change_crank_state", "HELD")

func grab_machine(machine: RigidBody3D) -> void:
	held_machine = machine
	machine.sleeping = false
	add_collision_exception_with(machine)
	
func update_held_machine() -> void:
	if held_machine == null:
		return
	var target_position = head.global_position - head.global_basis.z * hold_distance
	var difference = target_position - held_machine.global_position
	var force = difference * GRAB_STIFFNESS
	force -= held_machine.linear_velocity * GRAB_DAMPING
	force = force.limit_length(MAX_GRAB_FORCE)
	held_machine.apply_central_force(force)
	
func release_machine() -> void:
	remove_collision_exception_with(held_machine)
	held_machine = null

func _unhandled_input(event: InputEvent) -> void:
	
	# Body & Head rotation
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-88.0), deg_to_rad(88.0))
	
	# Escape releases mouse
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	# Left-click captures mouse
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	# Machine distance
	if event is InputEventMouseButton and held_machine != null:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			hold_distance = minf(hold_distance + 0.5, MAX_HOLD_DISTANCE)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			hold_distance = maxf(hold_distance - 0.5, MIN_HOLD_DISTANCE)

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
	velocity += wind_velocity
	
	move_and_slide()
	update_held_machine()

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
		"GRAB":
			e_interact_text.emit("E - GRAB MACHINE")
		"":
			e_interact_text.emit("")
	
	if action == "DETACH" and Input.is_action_pressed("crank"):
		attached_machine.crank(delta)
	
	if Input.is_action_just_pressed("interact"):
		interact(action)
