extends RigidBody3D

# Paramètres de contrôle
@export var engine_power := 40.0
@export var steering_power := 1.0
@export var boost_multiplier := 2.0

# Système de boost
@export var max_boost := 100.0
@export var boost_consumption := 30.0
@export var boost_recharge := 20.0

# Système de saut
@export var jump_force := 15.0
@export var double_jump_force := 12.0
@export var air_control := 0.5

var current_boost := 100.0
var boost_active := false

# Variables de saut
var can_jump := true
var can_double_jump := false
var jump_timer := 0.0
var max_jump_delay := 1.5

signal boost_changed(value)

func _ready():
	current_boost = max_boost

func is_on_ground() -> bool:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 1.0)
	var result = space_state.intersect_ray(query)
	return result.size() > 0

func _physics_process(delta):
	# Récupérer les inputs - Joueur 1
	var forward = 0.0
	var turn = 0.0
	
	if Input.is_action_pressed("p1_forward"):
		forward -= 1.0
	if Input.is_action_pressed("p1_backward"):
		forward += 1.0
	if Input.is_action_pressed("p1_left"):
		turn += 10.0
	if Input.is_action_pressed("p1_right"):
		turn -= 10.0
	
	# Vérifier si on est au sol
	var grounded = is_on_ground()
	
	# Gestion du saut
	if grounded:
		can_jump = true
		can_double_jump = false
		jump_timer = 0.0
	else:
		jump_timer += delta
		if jump_timer > max_jump_delay:
			can_double_jump = false
	
	# Input de saut - Joueur 1
	if Input.is_action_just_pressed("p1_jump"):
		if can_jump and grounded:
			# Premier saut
			apply_central_impulse(Vector3.UP * jump_force)
			can_jump = false
			can_double_jump = true
		elif can_double_jump and not grounded:
			# Double saut
			linear_velocity.y = 0
			apply_central_impulse(Vector3.UP * double_jump_force)
			can_double_jump = false
	
	# Gestion du boost - Joueur 1
	var boost_input = Input.is_action_pressed("p1_boost")
	boost_active = boost_input and current_boost > 0
	
	if boost_active:
		current_boost -= boost_consumption * delta
		current_boost = max(0, current_boost)
	else:
		current_boost += boost_recharge * delta
		current_boost = min(max_boost, current_boost)
	
	boost_changed.emit(current_boost)
	
	# Appliquer la force motrice
	var power = engine_power
	if boost_active:
		power *= boost_multiplier
	
	# Réduire le contrôle en l'air
	if not grounded:
		power *= air_control
	
	var force_direction = -transform.basis.z * forward * power
	apply_central_force(force_direction)
	
	# Appliquer la rotation
	var steering = steering_power
	if not grounded:
		steering *= air_control
	
	var torque = Vector3.UP * turn * steering
	apply_torque(torque)
	
	# Limiter la vitesse maximale
	var max_speed = 30.0
	if linear_velocity.length() > max_speed:
		linear_velocity = linear_velocity.normalized() * max_speed
	
	# Plaquer au sol
	if not grounded and linear_velocity.y < 0:
		apply_central_force(Vector3.DOWN * 50.0)
