extends RigidBody3D

# Paramètres de contrôle
@export var engine_power := 50.0
@export var steering_power := 2.0
@export var boost_multiplier := 2.0

var boost_active := false

func _ready():
	pass
	
func is_on_ground() -> bool:
	# Raycast vers le bas pour vérifier le sol
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 1.0)
	var result = space_state.intersect_ray(query)
	return result.size() > 0

func _physics_process(_delta):
	# Récupérer les inputs
	var forward = Input.get_axis("ui_down", "ui_up")
	var turn = Input.get_axis("ui_left", "ui_right")
	boost_active = Input.is_action_pressed("ui_accept")  # Espace pour boost
	
	# Appliquer la force motrice
	var power = engine_power
	if boost_active:
		power *= boost_multiplier
	
	var force_direction = -transform.basis.z * forward * power
	apply_central_force(force_direction)
	
	# Appliquer la rotation
	var torque = Vector3.UP * -turn * steering_power
	apply_torque(torque)
	
	# Limiter la vitesse maximale (optionnel)
	var max_speed = 30.0
	if linear_velocity.length() > max_speed:
		linear_velocity = linear_velocity.normalized() * max_speed
		
	if not is_on_ground():
		apply_central_force(Vector3.DOWN * 50.0)  # Ajustez la valeur
