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

signal boost_changed(value)

var inputs_enabled := true

func _ready():
	current_boost = max_boost

func is_on_ground() -> bool:
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 1.0)
	var result = space_state.intersect_ray(query)
	return result.size() > 0

func _physics_process(delta):
	if not inputs_enabled:
		return
	# Récupérer les inputs - Joueur 1
	var forward = 0.0
	var turn = 0.0
	
	if Input.is_action_pressed("p1_forward"):
		forward -= 1.0
	if Input.is_action_pressed("p1_backward"):
		forward += 1.0
	if Input.is_action_pressed("p1_left"):
		turn += 15.0
	if Input.is_action_pressed("p1_right"):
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
		
	# À la fin de _physics_process, ajoute :
	check_flip_status(delta)
	check_out_of_bounds()
	
# Vérifie si la voiture est retournée
func check_flip_status(delta):
	if not auto_correct_enabled:
		return
	
	# 1. On ne vérifie QUE si la voiture touche le sol.
	# Si on est en l'air, on a le droit de faire des tonneaux !
	if not is_on_ground():
		flip_timer = 0.0
		return
	
	# 2. Récupérer l'orientation verticale de la voiture
	# transform.basis.y correspond au vecteur qui sort du toit de la voiture
	var car_up = transform.basis.y.dot(Vector3.UP)
	
	# 3. Vérifier l'angle
	# Si < 0.4, cela signifie que la voiture est penchée à plus de ~65 degrés
	# Cela couvre donc : être sur le toit (négatif) ET être sur le côté (proche de 0)
	if car_up < 0.4:
		flip_timer += delta
		
		# Astuce visuelle (optionnelle) : On peut afficher un petit message ou un son ici
		if flip_timer > 0.5 and flip_timer < 0.6:
			print("La voiture va être redressée...")
		
		# Si la situation dure plus longtemps que le délai (ex: 2 secondes)
		if flip_timer >= flip_check_delay:
			reset_car_orientation()
			flip_timer = 0.0
	else:
		# Si la voiture est à peu près droite, on reset le timer
		flip_timer = 0.0

# Remet la voiture sur ses roues
func reset_car_orientation():
	# Arrêter tous les mouvements
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	
	# Calculer la nouvelle rotation (garde seulement la rotation Y)
	var current_y_rotation = rotation.y
	
	# Remettre la voiture droite, en gardant sa direction
	rotation = Vector3(0, current_y_rotation, 0)
	
	# Remonter légèrement pour éviter d'être coincé
	global_position.y += 2.0
	
	print("Voiture remise sur ses roues!")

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
	
	# Position de départ (à adapter selon ton jeu)
	# Pour le joueur 1 : (-30, 1, 0)
	# Pour le joueur 2 : (30, 1, 0)
	var spawn_pos = Vector3(-30, 1, 0)  # Modifie selon le joueur
	var spawn_rot = Vector3(0, deg_to_rad(90), 0)
	
	global_position = spawn_pos
	rotation = spawn_rot
	
	print("Voiture replacée!")
