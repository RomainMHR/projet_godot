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

# Nouveaux paramètres de correction
@export var auto_correct_enabled := true
@export var flip_check_delay := 2.0  # Temps avant de vérifier si retourné
@export var out_of_bounds_distance := 45.0  # Distance max du centre

var flip_timer := 0.0
var is_flipped := false

var inputs_enabled := true

signal boost_changed(value)

func _ready():
	current_boost = max_boost

func is_on_ground() -> bool:
	var space_state = get_world_3d().direct_space_state
	# On lance 4 rayons depuis les coins de la voiture pour une meilleure détection
	var raycast_distance = 1.5
	var raycast_positions = [
		Vector3(0.8, 0, 0.8),    # Avant-droit
		Vector3(-0.8, 0, 0.8),   # Avant-gauche
		Vector3(0.8, 0, -0.8),   # Arrière-droit
		Vector3(-0.8, 0, -0.8)   # Arrière-gauche
	]
	
	for local_pos in raycast_positions:
		# Convertir la position locale en position globale
		var world_pos = global_position + transform.basis * local_pos
		# Lancer un rayon vers le bas
		var query = PhysicsRayQueryParameters3D.create(world_pos, world_pos + Vector3.DOWN * raycast_distance)
		var result = space_state.intersect_ray(query)
		
		# Si au moins un rayon touche le sol, on est au sol
		if result.size() > 0:
			return true
	
	return false

func _physics_process(delta):
	if not inputs_enabled:
		return
	# Récupérer les inputs - Joueur 2
	var forward = 0.0
	var turn = 0.0
	
	if Input.is_action_pressed("p2_forward"):
		forward -= 1.0
	if Input.is_action_pressed("p2_backward"):
		forward += 1.0
	if Input.is_action_pressed("p2_left"):
		turn += 15.0
	if Input.is_action_pressed("p2_right"):
		turn -= 15.0
	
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
	
	# Input de saut - Joueur 2
	if Input.is_action_just_pressed("p2_jump"):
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
	
	# Gestion du boost - Joueur 2
	var boost_input = Input.is_action_pressed("p2_boost")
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
		
	# À la fin de _physics_process, ajoute :
	check_flip_status(delta)
	check_out_of_bounds()
	
# Vérifie si la voiture est retournée
func check_flip_status(delta):
	if not auto_correct_enabled:
		return
	
	# Récupérer l'orientation verticale de la voiture
	var car_up = transform.basis.y.dot(Vector3.UP)
	
	# Vérifier si la voiture est retournée ET qu'elle touche le sol
	# car_up > 0.7 = droite, car_up < 0.7 = retournée ou sur le côté
	if car_up < 0.7 and is_on_ground():
		flip_timer += delta
		
		if flip_timer >= flip_check_delay:
			print(">>> REDRESSEMENT <<<")
			reset_car_orientation()
			flip_timer = 0.0
	else:
		# Si la voiture est droite ou en l'air, on reset le timer
		flip_timer = 0.0

func reset_car_orientation():
	print("RESET - Position avant: ", global_position, " Rotation avant: ", rotation)
	
	# Arrêter tous les mouvements
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	
	# Garder SEULEMENT la rotation Y (direction)
	var current_y = rotation.y
	
	# Remettre complètement droite
	rotation = Vector3(0, current_y, 0)
	
	# Remonter pour éviter les collisions
	global_position.y += 3.0
	
	print("RESET - Position après: ", global_position, " Rotation après: ", rotation)

# Vérifie si la voiture est sortie du terrain
func check_out_of_bounds():
	var distance_from_center = global_position.length()
	
	# Si trop loin du centre
	if distance_from_center > out_of_bounds_distance:
		respawn_car()
	
	# Si tombée trop bas
	if global_position.y < -10:
		respawn_car()

# Replace la voiture à sa position de départ
func respawn_car():
	# Arrêter tous les mouvements
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	
	# Position de départ
	var spawn_pos = Vector3(30, 1, 0)
	var spawn_rot = Vector3(0, deg_to_rad(90), 0)
	
	global_position = spawn_pos
	rotation = spawn_rot
	
	print("Voiture replacée!")
