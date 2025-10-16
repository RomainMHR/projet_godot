extends RigidBody3D

# Paramètres de contrôle
@export var engine_power := 50.0
@export var steering_power := 2.0
@export var boost_multiplier := 2.0

# Système de boost
@export var max_boost := 100.0
@export var boost_consumption := 30.0  # Boost consommé par seconde
@export var boost_recharge := 20.0     # Boost rechargé par seconde

var current_boost := 100.0
var boost_active := false

signal boost_changed(value)  # Signal pour notifier l'UI

func _ready():
	current_boost = max_boost

func is_on_ground() -> bool:
	# Raycast vers le bas pour vérifier le sol
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 1.0)
	var result = space_state.intersect_ray(query)
	return result.size() > 0

func _physics_process(delta):
	# Récupérer les inputs
	var forward = Input.get_axis("ui_down", "ui_up")
	var turn = Input.get_axis("ui_left", "ui_right")
	
	# Gestion du boost
	var boost_input = Input.is_action_pressed("ui_accept")  # Espace
	boost_active = boost_input and current_boost > 0
	
	if boost_active:
		# Consommer le boost
		current_boost -= boost_consumption * delta
		current_boost = max(0, current_boost)  # Ne pas descendre sous 0
	else:
		# Recharger le boost
		current_boost += boost_recharge * delta
		current_boost = min(max_boost, current_boost)  # Ne pas dépasser max
	
	# Émettre le signal pour l'UI
	boost_changed.emit(current_boost)
	
	# Appliquer la force motrice
	var power = engine_power
	if boost_active:
		power *= boost_multiplier
	
	var force_direction = -transform.basis.z * forward * power
	apply_central_force(force_direction)
	
	# Appliquer la rotation
	var torque = Vector3.UP * -turn * steering_power
	apply_torque(torque)
	
	# Limiter la vitesse maximale
	var max_speed = 30.0
	if linear_velocity.length() > max_speed:
		linear_velocity = linear_velocity.normalized() * max_speed
		
	# Plaquer au sol
	if not is_on_ground():
		apply_central_force(Vector3.DOWN * 50.0)
