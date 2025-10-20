extends Node3D

signal goal_scored(team)  # Signal pour notifier qu'un but est marqué
signal reset_positions()  # Nouveau signal

@export var score_left := 0
@export var score_right := 0

func _ready():
	# Connecter les signaux des buts
	$GoalLeft.body_entered.connect(_on_goal_left_entered)
	$GoalRight.body_entered.connect(_on_goal_right_entered)

func _on_goal_left_entered(body):
	if body.name == "Ball":  # Vérifier que c'est bien le ballon
		score_right += 1  # L'équipe de droite marque
		print("Goal! Score Right: ", score_right)
		goal_scored.emit("right")
		reset_all()

func _on_goal_right_entered(body):
	if body.name == "Ball":
		score_left += 1  # L'équipe de gauche marque
		print("Goal! Score Left: ", score_left)
		goal_scored.emit("left")
		reset_all()

func reset_all():
	reset_ball()
	reset_positions.emit()  # Émettre le signal pour repositionner les voitures

func reset_ball():
	# Remettre le ballon au centre
	var ball = get_node_or_null("../Ball")  # Ajustez le chemin selon votre structure
	if ball:
		ball.global_position = Vector3(0, 2, 0)  # Position centrale
		ball.linear_velocity = Vector3.ZERO
		ball.angular_velocity = Vector3.ZERO
