extends Node3D

# On garde en mémoire qui on doit suivre (la voiture) et qui on doit regarder (le ballon)
var car: Node3D
var ball: Node3D

func _ready():
	# Le parent, c'est la voiture
	car = get_parent()
	
	# Comme pour la caméra, je me détache de la rotation de la voiture.
	# Si la voiture fait un tonneau, la flèche doit rester à plat !
	set_as_top_level(true)

func _process(_delta):
	# Si la voiture n'est plus là (fin du match), on arrête
	if not car: return
	
	# 1. Trouver le ballon si on ne l'a pas encore
	# On le cherche dans la scène principale
	if not ball:
		ball = get_tree().current_scene.find_child("Ball", true, false)
		return # On attend la prochaine frame si on ne l'a pas trouvé

	# 2. Suivre la voiture
	# La flèche se place exactement sur la voiture, mais un peu en hauteur (2m)
	global_position = car.global_position + Vector3(0, 1.0, 0)
	
	# 3. Regarder le ballon
	# look_at fait tourner le nœud pour qu'il pointe vers la cible
	look_at(ball.global_position, Vector3.UP)
	
	# 4. Aplatir la rotation
	# look_at va vouloir pencher la flèche vers le haut/bas si le ballon vole.
	# On force la rotation X et Z à 0 pour garder la flèche bien horizontale au sol.
	rotation.x = 0
	rotation.z = 0
