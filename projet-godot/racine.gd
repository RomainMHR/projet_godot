extends Node3D

@onready var score_label = $UI/ScoreLabel
@onready var boost_bar = $UI/ProgressBar
@onready var boost_bar2 = $UI/ProgressBar2
@onready var timer_label = $UI/TimerLabel
@onready var pause_panel = $UI/PausePanel
@onready var speed_label1 = $UI/SpeedLabel1
@onready var speed_label2 = $UI/SpeedLabel2
@onready var countdown_label = $UI/CountdownLabel
@onready var ball = $Ball

@export var match_duration := 300.0
var time_remaining := 0.0
var match_ended := false
var is_paused := false

# Positions de départ des voitures
var car1_start_position := Vector3(-30, 0.5, 0)
var car1_start_rotation := Vector3(0, deg_to_rad(90), 0)
var car2_start_position := Vector3(30, 0.5, 0)
var car2_start_rotation := Vector3(0, deg_to_rad(-90), 0)

# Objectifs
var achievements_p1: Achievements
var achievements_p2: Achievements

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
	
	# Initialiser les objectifs
	achievements_p1 = Achievements.new()
	achievements_p2 = Achievements.new()
	add_child(achievements_p1)
	add_child(achievements_p2)
	
	# Connecter les signaux
	achievements_p1.achievement_unlocked.connect(_on_achievement_unlocked_p1)
	achievements_p2.achievement_unlocked.connect(_on_achievement_unlocked_p2)
	
	# On attend une frame pour être sûr que tout est chargé
	await get_tree().process_frame
	# On lance le Kickoff
	start_kickoff()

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
		
		# Tracker si un joueur était en train de perdre
		var left = $Arena.score_left
		var right = $Arena.score_right
		if left < right:
			achievements_p1.set_was_losing()
		elif right < left:
			achievements_p2.set_was_losing()

func update_speed_displays():
	var car1 = $UI/SplitScreenContainer/Player1Container/Player1Viewport/Car
	var car2 = $UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2
	
	var speed1 = car1.linear_velocity.length() * 3.6
	var speed2 = car2.linear_velocity.length() * 3.6
	
	# NOUVEAU : Mettre à jour les objectifs de vitesse
	achievements_p1.update_max_speed(speed1)
	achievements_p2.update_max_speed(speed2)
	
	speed_label1.text = "%d km/h" % int(speed1)
	speed_label2.text = "%d km/h" % int(speed2)
	
	if speed1 > 80:
		speed_label1.add_theme_color_override("font_color", Color(1, 0.2, 0))
	elif speed1 > 50:
		speed_label1.add_theme_color_override("font_color", Color(1, 0.8, 0))
	else:
		speed_label1.add_theme_color_override("font_color", Color.WHITE)
	
	if speed2 > 80:
		speed_label2.add_theme_color_override("font_color", Color(0, 0.4, 1))
	elif speed2 > 50:
		speed_label2.add_theme_color_override("font_color", Color(0.4, 0.8, 1))
	else:
		speed_label2.add_theme_color_override("font_color", Color.WHITE)

func _on_goal_scored(team):
	ball.visible = false
	ball.freeze = true
	ball.linear_velocity = Vector3.ZERO
	# Incrémenter les buts pour les objectifs
	if team == "left":
		achievements_p1.add_goal()
	else:
		achievements_p2.add_goal()
	
	update_score_display()
	# Animation "GOAL!"
	await play_goal_animation(team) # On attend la fin de l'animation du texte GOAL
	
	# Petite pause dramatique supplémentaire
	await get_tree().create_timer(1.0).timeout
	
	# Si le match n'est pas fini, on lance le compte à rebours
	if not match_ended:
		start_kickoff()

# Callbacks pour afficher les objectifs débloqués
func _on_achievement_unlocked_p1(nom: String, description: String, icon: String):
	show_achievement_popup(nom, description, icon, Color(1, 0.2, 0))

func _on_achievement_unlocked_p2(nom: String, description: String, icon: String):
	show_achievement_popup(nom, description, icon, Color(0, 0.4, 1))

# NOUVEAU : Popup d'objectif débloqué
func show_achievement_popup(achievement_name: String, description: String, icon: String, color: Color):
	var popup = Panel.new()
	popup.custom_minimum_size = Vector2(400, 120)
	popup.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	popup.position = Vector2(-420, -140)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 5)
	popup.add_child(vbox)
	
	# Titre
	var title = Label.new()
	title.text = "🏆 OBJECTIF DÉBLOQUÉ!"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1, 0.8, 0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	
	# Icône + Nom
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(hbox)
	
	var icon_label = Label.new()
	icon_label.text = icon
	icon_label.add_theme_font_size_override("font_size", 32)
	hbox.add_child(icon_label)
	
	var name_label = Label.new()
	name_label.text = " " + achievement_name
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override("font_color", color)
	hbox.add_child(name_label)
	
	# Description
	var desc_label = Label.new()
	desc_label.text = description
	desc_label.add_theme_font_size_override("font_size", 14)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(desc_label)
	
	$UI.add_child(popup)
	
	# Animation d'entrée
	popup.modulate.a = 0
	popup.position.x += 50
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "modulate:a", 1.0, 0.3)
	tween.tween_property(popup, "position:x", -420, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# Disparition après 3 secondes
	await get_tree().create_timer(3.0).timeout
	tween = create_tween()
	tween.tween_property(popup, "modulate:a", 0.0, 0.3)
	tween.tween_property(popup, "position:x", -470, 0.3)
	await tween.finished
	popup.queue_free()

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

func play_goal_animation(team: String):
	var goal_label = Label.new()
	goal_label.text = "GOAL!"
	goal_label.add_theme_font_size_override("font_size", 120)
	goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	if team == "left":
		goal_label.add_theme_color_override("font_color", Color(1, 0.2, 0))
	else:
		goal_label.add_theme_color_override("font_color", Color(0, 0.4, 1))
	
	goal_label.set_anchors_preset(Control.PRESET_CENTER)
	goal_label.position = Vector2(-200, -100)
	goal_label.size = Vector2(400, 200)
	
	$UI.add_child(goal_label)
	
	goal_label.modulate.a = 0
	goal_label.scale = Vector2(0.1, 0.1)
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(goal_label, "modulate:a", 1.0, 0.2)
	tween.tween_property(goal_label, "scale", Vector2(1.3, 1.3), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	tween.chain()
	tween.tween_property(goal_label, "scale", Vector2(1.0, 1.0), 0.2)
	
	tween.chain()
	tween.tween_property(goal_label, "modulate:a", 0.0, 0.3)
	tween.tween_property(goal_label, "scale", Vector2(2.0, 2.0), 0.3)
	
	await tween.finished
	goal_label.queue_free()
	
	shake_score_label()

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
	
	# NOUVEAU : Vérifier les objectifs de fin de match
	achievements_p1.check_match_end(left > right, right)
	achievements_p2.check_match_end(right > left, left)
	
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
	
	show_end_panel_with_achievements(winner_text, winner_color, left, right)

# Panneau de fin avec objectifs
func show_end_panel_with_achievements(winner_text: String, winner_color: Color, score_left: int, score_right: int):
	var winner_label = $UI/EndMatchPanel/VBoxContainer/WinnerLabel
	var score_final = $UI/EndMatchPanel/VBoxContainer/ScoreLabel
	var return_btn = $UI/EndMatchPanel/VBoxContainer/ReturnButton
	var vbox = $UI/EndMatchPanel/VBoxContainer
	
	$UI/ScoreLabel.visible = false
	
	# Nettoyer les anciens éléments
	for child in vbox.get_children():
		if child != winner_label and child != score_final and child != return_btn:
			child.queue_free()
	
	winner_label.text = winner_text
	winner_label.add_theme_color_override("font_color", winner_color)
	score_final.text = "Score Final\n%d - %d" % [score_left, score_right]
	
	# NOUVEAU : Panneau des objectifs
	var achievements_scroll = ScrollContainer.new()
	achievements_scroll.custom_minimum_size = Vector2(800, 400)
	vbox.add_child(achievements_scroll)
	vbox.move_child(achievements_scroll, 2)
	
	var achievements_container = VBoxContainer.new()
	achievements_scroll.add_child(achievements_container)
	
	# Titre
	var title = Label.new()
	title.text = "🏆 OBJECTIFS DU MATCH"
	title.add_theme_font_size_override("font_size", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	achievements_container.add_child(title)
	
	# Progression globale
	var total_unlocked = achievements_p1.get_unlocked_count() + achievements_p2.get_unlocked_count()
	var total_possible = achievements_p1.get_total_count() * 2
	
	var progress = Label.new()
	progress.text = "Débloqués ce match: %d/%d" % [total_unlocked, total_possible]
	progress.add_theme_font_size_override("font_size", 18)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	achievements_container.add_child(progress)
	
	# Objectifs par joueur
	for player_data in [
		{"name": "🔴 JOUEUR ROUGE", "achievements": achievements_p1, "color": Color(1, 0.2, 0)},
		{"name": "🔵 JOUEUR BLEU", "achievements": achievements_p2, "color": Color(0, 0.4, 1)}
	]:
		var player_title = Label.new()
		player_title.text = player_data["name"]
		player_title.add_theme_font_size_override("font_size", 24)
		player_title.add_theme_color_override("font_color", player_data["color"])
		player_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		achievements_container.add_child(player_title)
		
		var player_achievements: Achievements = player_data["achievements"]
		
		# Grille d'objectifs
		var grid = GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 20)
		grid.add_theme_constant_override("v_separation", 10)
		achievements_container.add_child(grid)
		
		for achievement_id in player_achievements.achievements.keys():
			var achievement = player_achievements.achievements[achievement_id]
			var panel = Panel.new()
			panel.custom_minimum_size = Vector2(350, 80)
			
			var hbox = HBoxContainer.new()
			hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
			hbox.add_theme_constant_override("separation", 15)
			panel.add_child(hbox)
			
			# Icône
			var icon = Label.new()
			icon.text = achievement["icon"]
			icon.add_theme_font_size_override("font_size", 40)
			hbox.add_child(icon)
			
			# Nom + Description
			var info_vbox = VBoxContainer.new()
			hbox.add_child(info_vbox)
			
			var name_label = Label.new()
			name_label.text = achievement["name"]
			name_label.add_theme_font_size_override("font_size", 18)
			info_vbox.add_child(name_label)
			
			var desc_label = Label.new()
			desc_label.text = achievement["description"]
			desc_label.add_theme_font_size_override("font_size", 12)
			desc_label.modulate = Color(0.8, 0.8, 0.8)
			info_vbox.add_child(desc_label)
			
			# Statut
			var status = Label.new()
			if achievement["unlocked"]:
				status.text = "✅"
				panel.modulate = Color(1, 1, 1, 1)
			else:
				status.text = "🔒"
				panel.modulate = Color(0.5, 0.5, 0.5, 0.7)
			status.add_theme_font_size_override("font_size", 24)
			hbox.add_child(status)
			
			grid.add_child(panel)
	
	# Connecter le bouton retour
	if not return_btn.pressed.is_connected(_on_return_to_menu):
		return_btn.pressed.connect(_on_return_to_menu)
	
	# Animation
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
	
func start_kickoff():
	var car1 = $UI/SplitScreenContainer/Player1Container/Player1Viewport/Car
	var car2 = $UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2
	
	# 1. Couper les inputs et figer la physique
	car1.inputs_enabled = false  # <-- NOUVEAU
	car2.inputs_enabled = false  # <-- NOUVEAU
	car1.freeze = true
	car2.freeze = true
	
	ball.visible = false
	ball.freeze = true
	
	# 2. Reset positions (Important de le faire APRES avoir coupé les inputs)
	$Arena.reset_all()
	
	# Sécurité supplémentaire : Forcer l'arrêt total
	car1.linear_velocity = Vector3.ZERO
	car1.angular_velocity = Vector3.ZERO
	car2.linear_velocity = Vector3.ZERO
	car2.angular_velocity = Vector3.ZERO
	
	# 3. Animation du compte à rebours
	countdown_label.visible = true
	var counts = ["3", "2", "1", "GO!"]
	
	for text in counts:
		countdown_label.text = text
		# Si on arrive au texte "GO!", on fait apparaître le ballon
		if text == "GO!":
			ball.visible = true   # Le ballon devient visible
			ball.freeze = false   # La physique reprend (il tombe)
			countdown_label.visible = false
			car1.freeze = false
			car2.freeze = false
			car1.inputs_enabled = true
			car2.inputs_enabled = true
		
		if not is_inside_tree(): return 
		await get_tree().create_timer(1.0).timeout
