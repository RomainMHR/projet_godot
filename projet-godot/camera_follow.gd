extends Node3D

# Paramètres pour régler la caméra facilement depuis l'éditeur
@export var distance := 6.0        # À quelle distance je suis derrière
@export var height := 2.5          # À quelle hauteur je suis
@export var smooth_speed := 5.0    # Pour donner un effet fluide (retard)
@export var look_at_offset := Vector3(0, 1.0, 0) # Pour regarder un peu au-dessus de la voiture

var target: Node3D # La voiture qu'on suit

func _ready():
	# La cible, c'est le parent (la voiture)
	target = get_parent()
	
	# Je détache la caméra de la voiture.
	set_as_top_level(true)

func _physics_process(delta):
	# Si la voiture n'existe plus, on arrête
	if not target:
		return
		
	# 1. Où je dois me placer ?
	# Je récupère la direction de la voiture, mais je la mets à plat (y=0)
	# pour ne pas que la caméra rentre dans le sol si la voiture cabre.
	# Note : J'ai enlevé le "-" car ma voiture est modélisée en Z positif.
	var car_forward = target.global_transform.basis.z
	car_forward.y = 0 
	car_forward = car_forward.normalized()
	
	# Petite sécurité si le vecteur est nul
	if car_forward.length() == 0:
		car_forward = Vector3.FORWARD
		
	# Je calcule la position idéale : Derrière la voiture + Hauteur
	var target_pos = target.global_position - (car_forward * distance)
	target_pos.y += height
	
	# 2. Mouvement fluide
	# J'utilise lerp pour aller doucement vers la position cible
	global_position = global_position.lerp(target_pos, smooth_speed * delta)
	
	# 3. Orientation
	# Je regarde toujours vers la voiture (un peu au-dessus du centre)
	look_at(target.global_position + look_at_offset, Vector3.UP)
