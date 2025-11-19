extends Node3D

# Paramètres de la caméra
@export var distance := 6.0        # Distance derrière la voiture
@export var height := 2.5          # Hauteur au-dessus de la voiture
@export var smooth_speed := 5.0    # Vitesse de lissage (plus bas = plus fluide mais plus de retard)
@export var look_at_offset := Vector3(0, 1.0, 0) # Regarder un peu au-dessus du centre de la voiture

# La cible à suivre (sera automatiquement le parent, c'est-à-dire la voiture)
var target: Node3D

func _ready():
	# Récupérer la voiture (le nœud parent)
	target = get_parent()
	
	# IMPORTANT : Ceci détache le transform de la caméra de celui de la voiture.
	# La caméra ne bougera plus automatiquement avec le parent, on doit la bouger nous-mêmes par code.
	set_as_top_level(true)

func _physics_process(delta):
	if not target:
		return
		
	# 1. Calculer la position idéale de la caméra
	# On prend la direction "avant" de la voiture, mais on ignore son inclinaison (pitch/roll)
	# On garde seulement la rotation Y (gauche/droite) pour rester derrière elle
	var car_forward = target.global_transform.basis.z
	car_forward.y = 0 # On aplatit le vecteur pour qu'il soit horizontal
	car_forward = car_forward.normalized()
	
	# Si la voiture est parfaitement verticale (cas rare), on garde la direction actuelle
	if car_forward.length() == 0:
		car_forward = Vector3.FORWARD
		
	# Position cible : Derrière la voiture (-car_forward * distance) + Hauteur
	var target_pos = target.global_position - (car_forward * distance)
	target_pos.y += height
	
	# 2. Déplacer la caméra vers la position cible avec lissage (Lerp)
	global_position = global_position.lerp(target_pos, smooth_speed * delta)
	
	# 3. Regarder la voiture
	# On regarde la voiture + un petit offset vers le haut pour ne pas viser les roues
	look_at(target.global_position + look_at_offset, Vector3.UP)
