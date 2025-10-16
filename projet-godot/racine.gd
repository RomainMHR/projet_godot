extends Node3D

@onready var score_label = $UI/ScoreLabel
@onready var boost_bar = $UI/ProgressBar

func _ready():
	# Connecter le signal de l'arène
	$Arena.goal_scored.connect(_on_goal_scored)
	update_score_display()
	
	# Connecter le signal de boost de la voiture
	$Car.boost_changed.connect(_on_boost_changed)

func _on_goal_scored(_team):
	update_score_display()

func update_score_display():
	var left = $Arena.score_left
	var right = $Arena.score_right
	score_label.text = "%d - %d" % [left, right]

func _on_boost_changed(value):
	# Mettre à jour la barre de boost
	boost_bar.value = value
