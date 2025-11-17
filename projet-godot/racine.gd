extends Node3D

@onready var score_label = $UI/ScoreLabel
@onready var boost_bar = $UI/ProgressBar
@onready var boost_bar2 = $UI/ProgressBar2
@onready var timer_label = $UI/TimerLabel
@onready var pause_panel = $UI/PausePanel
@onready var speed_label1 = $UI/SpeedLabel1
@onready var speed_label2 = $UI/SpeedLabel2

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
	
	if has_node("UI/EndMatchPanel/VBoxContainer/ReturnButton"):
		$UI/EndMatchPanel/VBoxContainer/ReturnButton.pressed.connect(_on_return_to_menu)

func _input(event):
	if event.is_action_pressed("pause") and not match_ended:
		toggle_pause()

func toggle_pause():
	is_paused = !is_paused
	
	if is_paused:
		get_tree().paused = true
		pause_panel.visible = true
	else:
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
		update_speed_displays()

func update_speed_displays():
	var car1 = $UI/SplitScreenContainer/Player1Container/Player1Viewport/Car
	var car2 = $UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2
	
	# Calculer vitesse en km/h (multiplier par 3.6 pour convertir m/s en km/h)
	var speed1 = car1.linear_velocity.length() * 3.6
	var speed2 = car2.linear_velocity.length() * 3.6
	
	# Afficher avec couleur selon vitesse
	speed_label1.text = "%d km/h" % int(speed1)
	speed_label2.text = "%d km/h" % int(speed2)
	
	# Changer couleur selon vitesse
	if speed1 > 80:
		speed_label1.add_theme_color_override("font_color", Color(1, 0.2, 0))  # Rouge rapide
	elif speed1 > 50:
		speed_label1.add_theme_color_override("font_color", Color(1, 0.8, 0))  # Orange moyen
	else:
		speed_label1.add_theme_color_override("font_color", Color.WHITE)  # Blanc lent
	
	if speed2 > 80:
		speed_label2.add_theme_color_override("font_color", Color(0, 0.4, 1))  # Bleu rapide
	elif speed2 > 50:
		speed_label2.add_theme_color_override("font_color", Color(0.4, 0.8, 1))  # Cyan moyen
	else:
		speed_label2.add_theme_color_override("font_color", Color.WHITE)  # Blanc lent

func _on_goal_scored(team):
	update_score_display()
	play_goal_animation(team)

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

# NOUVEAU : Animation de but
func play_goal_animation(team: String):
	# Créer un label temporaire pour "GOAL!"
	var goal_label = Label.new()
	goal_label.text = "GOAL!"
	goal_label.add_theme_font_size_override("font_size", 120)
	goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Couleur selon l'équipe
	if team == "left":
		goal_label.add_theme_color_override("font_color", Color(1, 0.2, 0))  # Rouge
	else:
		goal_label.add_theme_color_override("font_color", Color(0, 0.4, 1))  # Bleu
	
	# Position au centre de l'écran
	goal_label.set_anchors_preset(Control.PRESET_CENTER)
	goal_label.position = Vector2(-200, -100)
	goal_label.size = Vector2(400, 200)
	
	# Ajouter à l'UI
	$UI.add_child(goal_label)
	
	# Animation
	goal_label.modulate.a = 0
	goal_label.scale = Vector2(0.1, 0.1)
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	# Apparition + zoom
	tween.tween_property(goal_label, "modulate:a", 1.0, 0.2)
	tween.tween_property(goal_label, "scale", Vector2(1.3, 1.3), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# Attendre un peu
	tween.chain()
	tween.tween_property(goal_label, "scale", Vector2(1.0, 1.0), 0.2)
	
	# Disparition
	tween.chain()
	tween.tween_property(goal_label, "modulate:a", 0.0, 0.3)
	tween.tween_property(goal_label, "scale", Vector2(2.0, 2.0), 0.3)
	
	# Supprimer après animation
	await tween.finished
	goal_label.queue_free()
	
	# Shake du score
	shake_score_label()

# NOUVEAU : Shake du score
func shake_score_label():
	var original_pos = score_label.position
	var shake_amount = 10.0
	var shake_duration = 0.5
	var shake_steps = 10
	
	for i in range(shake_steps):
		var offset = Vector2(
			randf_range(-shake_amount, shake_amount),
			randf_range(-shake_amount, shake_amount)
		)
		score_label.position = original_pos + offset
		await get_tree().create_timer(shake_duration / shake_steps).timeout
	
	score_label.position = original_pos

func end_match():
	print("Match terminé!")
	var left = $Arena.score_left
	var right = $Arena.score_right
	
	$UI/SplitScreenContainer/Player1Container/Player1Viewport/Car.set_physics_process(false)
	$UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2.set_physics_process(false)
	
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
	
	show_end_panel(winner_text, winner_color, left, right)

func show_end_panel(winner_text: String, winner_color: Color, score_left: int, score_right: int):
	var winner_label = $UI/EndMatchPanel/VBoxContainer/WinnerLabel
	var score_final = $UI/EndMatchPanel/VBoxContainer/ScoreLabel
	var return_btn = $UI/EndMatchPanel/VBoxContainer/ReturnButton
	var score_in_game = $UI/ScoreLabel
	
	score_in_game.visible = false	
	winner_label.text = winner_text
	winner_label.add_theme_color_override("font_color", winner_color)
	score_final.text = "Score Final\n%d - %d" % [score_left, score_right]
	
	if not return_btn.pressed.is_connected(_on_return_to_menu):
		return_btn.pressed.connect(_on_return_to_menu)
	
	end_match_panel.visible = true
	end_match_panel.modulate.a = 0
	
	var tween = create_tween()
	tween.tween_property(end_match_panel, "modulate:a", 1.0, 0.5)
	
	winner_label.scale = Vector2(0.5, 0.5)
	tween.parallel().tween_property(winner_label, "scale", Vector2(1.2, 1.2), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	tween.tween_property(winner_label, "scale", Vector2(1.0, 1.0), 0.3)

func _on_return_to_menu():
	get_tree().change_scene_to_file("res://main_menu.tscn")

func _on_resume_pressed():
	toggle_pause()

func _on_restart_pressed():
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_menu_pressed():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")
