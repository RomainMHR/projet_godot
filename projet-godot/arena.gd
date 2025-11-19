extends Node3D

# Je crée des signaux pour prévenir le script principal quand il se passe un truc
signal goal_scored(team)
signal reset_positions()

# Variables pour suivre le score localement
@export var score_left := 0
@export var score_right := 0

func _ready():
	# Je connecte les zones de but aux fonctions
	$GoalLeft.body_entered.connect(_on_goal_left_entered)
	$GoalRight.body_entered.connect(_on_goal_right_entered)

# Quand quelque chose rentre dans le but de gauche
func _on_goal_left_entered(body):
	if body.name == "Ball":  # Je vérifie que c'est bien le ballon
		score_right += 1  # C'est l'équipe de droite qui marque
		print("Goal! Score Right: ", score_right)
		goal_scored.emit("right") # J'envoie le signal au "Main"
		# Je ne reset pas tout de suite, c'est racine.gd qui gère le timing maintenant

# Quand quelque chose rentre dans le but de droite
func _on_goal_right_entered(body):
	if body.name == "Ball":
		score_left += 1
		print("Goal! Score Left: ", score_left)
		goal_scored.emit("left")

# Fonction pour tout remettre à zéro (appelée par racine.gd)
func reset_all():
	reset_ball()
	reset_positions.emit() # Je dis aux voitures de se replacer

func reset_ball():
	# Je remets le ballon pile au centre
	var ball = get_node_or_null("../Ball")
	if ball:
		ball.global_position = Vector3(0, 2, 0) # Un peu en l'air
		ball.linear_velocity = Vector3.ZERO     # J'arrête son mouvement
		ball.angular_velocity = Vector3.ZERO    # J'arrête sa rotation
