extends Node3D

@onready var score_label = $UI/ScoreLabel
@onready var boost_bar = $UI/ProgressBar
@onready var boost_bar2 = $UI/ProgressBar2
@onready var timer_label = $UI/TimerLabel
@onready var pause_panel = $UI/PausePanel

@export var match_duration := 300.0
var time_remaining := 0.0
var match_ended := false
var is_paused := false

# Positions de départ des voitures
var car1_start_position := Vector3(-30, 0.5, 0)
var car1_start_rotation := Vector3(0, deg_to_rad(90), 0)
var car2_start_position := Vector3(30, 0.5, 0)
var car2_start_rotation := Vector3(0, deg_to_rad(-90), 0)

func _ready():
	$Arena.goal_scored.connect(_on_goal_scored)
	$Arena.reset_positions.connect(_on_reset_positions)
	update_score_display()
	
	# Connecter les deux voitures
	$UI/SplitScreenContainer/Player1Container/Player1Viewport/Car.boost_changed.connect(_on_boost_changed_p1)
	$UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2.boost_changed.connect(_on_boost_changed_p2)
	
	# Connecter les boutons du menu pause
	$UI/PausePanel/VBoxContainer/ResumeButton.pressed.connect(_on_resume_pressed)
	$UI/PausePanel/VBoxContainer/RestartButton.pressed.connect(_on_restart_pressed)
	$UI/PausePanel/VBoxContainer/MenuButton.pressed.connect(_on_menu_pressed)
	
	time_remaining = GlobalSettings.match_duration
	update_timer_display()
	
	# Si vous utilisez le panneau de fin
	if has_node("UI/EndMatchPanel/VBoxContainer/ReturnButton"):
		$UI/EndMatchPanel/VBoxContainer/ReturnButton.pressed.connect(_on_return_to_menu)

func _input(event):
	# Détecter la touche Échap
	if event.is_action_pressed("pause") and not match_ended:
		toggle_pause()

func toggle_pause():
	is_paused = !is_paused
	
	if is_paused:
		# Mettre le jeu en pause
		get_tree().paused = true
		pause_panel.visible = true
	else:
		# Reprendre le jeu
		get_tree().paused = false
		pause_panel.visible = false

func _process(delta):
	if not match_ended:
		time_remaining -= delta
		
		if time_remaining <= 0:
			time_remaining = 0
			match_ended = true
			end_match()
		
		update_timer_display()

func _on_goal_scored(_team):
	update_score_display()

func _on_reset_positions():
	var car1 = $UI/SplitScreenContainer/Player1Container/Player1Viewport/Car
	var car2 = $UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2
	
	car1.global_position = car1_start_position
	car1.rotation = car1_start_rotation
	car1.linear_velocity = Vector3.ZERO
	car1.angular_velocity = Vector3.ZERO
	
	car2.global_position = car2_start_position
	car2.rotation = car2_start_rotation
	car2.linear_velocity = Vector3.ZERO
	car2.angular_velocity = Vector3.ZERO

func update_score_display():
	var left = $Arena.score_left
	var right = $Arena.score_right
	score_label.text = "%d - %d" % [left, right]

func update_timer_display():
	var minutes = int(time_remaining) / 60.0
	var seconds = int(time_remaining) % 60
	timer_label.text = "%d:%02d" % [minutes, seconds]
	
	if time_remaining <= 30:
		timer_label.add_theme_color_override("font_color", Color.RED)
	else:
		timer_label.add_theme_color_override("font_color", Color.WHITE)

func _on_boost_changed_p1(value):
	boost_bar.value = value

func _on_boost_changed_p2(value):
	boost_bar2.value = value

@onready var end_match_panel = $UI/EndMatchPanel

func end_match():
	print("Match terminé!")
	var left = $Arena.score_left
	var right = $Arena.score_right
	
	# Arrêter les voitures
	$UI/SplitScreenContainer/Player1Container/Player1Viewport/Car.set_physics_process(false)
	$UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2.set_physics_process(false)
	
	# Déterminer le gagnant
	var winner_text = ""
	var winner_color = Color.WHITE
	
	if left > right:
		winner_text = "ROUGE GAGNE!"
		winner_color = Color(1, 0.2, 0, 1)
	elif right > left:
		winner_text = "BLEU GAGNE!"
		winner_color = Color(0, 0.3, 1, 1)
	else:
		winner_text = "ÉGALITÉ!"
		winner_color = Color(1, 1, 0, 1)
	
	# Afficher le panneau avec animation
	show_end_panel(winner_text, winner_color, left, right)

func show_end_panel(winner_text: String, winner_color: Color, score_left: int, score_right: int):
	# Configurer le panneau
	var winner_label = $UI/EndMatchPanel/VBoxContainer/WinnerLabel
	var score_final = $UI/EndMatchPanel/VBoxContainer/ScoreLabel
	var return_btn = $UI/EndMatchPanel/VBoxContainer/ReturnButton
	var score_in_game = $UI/ScoreLabel
	
	score_in_game.visible = false	
	winner_label.text = winner_text
	winner_label.add_theme_color_override("font_color", winner_color)
	score_final.text = "Score Final\n%d - %d" % [score_left, score_right]
	
	# Connecter le bouton
	if not return_btn.pressed.is_connected(_on_return_to_menu):
		return_btn.pressed.connect(_on_return_to_menu)
	
	# Animation d'apparition
	end_match_panel.visible = true
	end_match_panel.modulate.a = 0
	
	var tween = create_tween()
	tween.tween_property(end_match_panel, "modulate:a", 1.0, 0.5)
	
	# Animation du texte gagnant
	winner_label.scale = Vector2(0.5, 0.5)
	tween.parallel().tween_property(winner_label, "scale", Vector2(1.2, 1.2), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	tween.tween_property(winner_label, "scale", Vector2(1.0, 1.0), 0.3)

func _on_return_to_menu():
	get_tree().change_scene_to_file("res://main_menu.tscn")

# Fonctions du menu pause
func _on_resume_pressed():
	toggle_pause()

func _on_restart_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_menu_pressed():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")
