extends Node3D

@onready var score_label = $UI/ScoreLabel
@onready var boost_bar = $UI/ProgressBar
@onready var timer_label = $UI/TimerLabel

@export var match_duration := 300.0  # 5 minutes en secondes (ajustable dans l'inspecteur)
var time_remaining := 0.0
var match_ended := false

func _ready():
	# Connecter le signal de l'arène
	$Arena.goal_scored.connect(_on_goal_scored)
	update_score_display()
	
	# Connecter le signal de boost de la voiture
	$Car.boost_changed.connect(_on_boost_changed)
	
	# Initialiser le timer
	time_remaining = match_duration
	update_timer_display()

func _process(delta):
	if not match_ended:
		# Décompter le temps
		time_remaining -= delta
		
		if time_remaining <= 0:
			time_remaining = 0
			match_ended = true
			end_match()
		
		update_timer_display()

func _on_goal_scored(_team):
	update_score_display()

func update_score_display():
	var left = $Arena.score_left
	var right = $Arena.score_right
	score_label.text = "%d - %d" % [left, right]

func update_timer_display():
	var minutes = int(time_remaining) / 60
	var seconds = int(time_remaining) % 60
	timer_label.text = "%d:%02d" % [minutes, seconds]
	
	# Changer la couleur si moins de 30 secondes
	if time_remaining <= 30:
		timer_label.add_theme_color_override("font_color", Color.RED)
	else:
		timer_label.add_theme_color_override("font_color", Color.WHITE)

func _on_boost_changed(value):
	# Mettre à jour la barre de boost
	boost_bar.value = value

func end_match():
	print("Match terminé!")
	var left = $Arena.score_left
	var right = $Arena.score_right
	
	if left > right:
		timer_label.text = "GAUCHE GAGNE!"
	elif right > left:
		timer_label.text = "DROITE GAGNE!"
	else:
		timer_label.text = "ÉGALITÉ!"
	
	# Optionnel : arrêter la voiture
	$Car.set_physics_process(false)
