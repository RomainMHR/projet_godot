extends Node3D

@onready var score_label = $UI/ScoreLabel

func _ready():
	# Connecter le signal de l'arène
	$Arena.goal_scored.connect(_on_goal_scored)
	update_score_display()

func _on_goal_scored(team):
	update_score_display()

func update_score_display():
	var left = $Arena.score_left
	var right = $Arena.score_right
	score_label.text = "%d - %d" % [left, right]
