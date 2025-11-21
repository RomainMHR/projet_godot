extends Node3D

# --- RÉFÉRENCES UI ---
# Je récupère tous les éléments de l'interface pour pouvoir les modifier via le code
@onready var score_label = $UI/ScoreLabel
@onready var boost_bar = $UI/ProgressBar
@onready var boost_bar2 = $UI/ProgressBar2
@onready var timer_label = $UI/TimerLabel
@onready var pause_panel = $UI/PausePanel
@onready var speed_label1 = $UI/SpeedLabel1
@onready var speed_label2 = $UI/SpeedLabel2
@onready var countdown_label = $UI/CountdownLabel
@onready var ball = $Ball
@onready var end_match_panel = $UI/EndMatchPanel
@onready var ambience_sound = $AmbienceSound
@onready var goal_sound = $GoalSound

# --- PARAMÈTRES DE JEU ---
@export var match_duration := 300.0 # Durée par défaut (sera écrasée par les options)
var time_remaining := 0.0
var match_ended := false
var is_paused := false

# Positions de départ pour replacer les voitures après un but
var car1_start_position := Vector3(-30, 0.5, 0)
var car1_start_rotation := Vector3(0, deg_to_rad(90), 0)
var car2_start_position := Vector3(30, 0.5, 0)
var car2_start_rotation := Vector3(0, deg_to_rad(-90), 0)

# Variables pour gérer les succès (trophées)
var achievements_p1: Achievements
var achievements_p2: Achievements

func _ready():
	# Je connecte les signaux de l'arène pour savoir quand un but est marqué
	$Arena.goal_scored.connect(_on_goal_scored)
	$Arena.reset_positions.connect(_on_reset_positions)
	update_score_display()
	
	# Je connecte les signaux de boost pour mettre à jour les barres de vie/boost
	$UI/SplitScreenContainer/Player1Container/Player1Viewport/Car.boost_changed.connect(_on_boost_changed_p1)
	$UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2.boost_changed.connect(_on_boost_changed_p2)
	
	# Configuration des boutons du menu pause
	$UI/PausePanel/VBoxContainer/ResumeButton.pressed.connect(_on_resume_pressed)
	$UI/PausePanel/VBoxContainer/RestartButton.pressed.connect(_on_restart_pressed)
	$UI/PausePanel/VBoxContainer/MenuButton.pressed.connect(_on_menu_pressed)
	
	# Je récupère la durée choisie dans le menu principal
	time_remaining = GlobalSettings.match_duration
	update_timer_display()
	
	if has_node("UI/EndMatchPanel/VBoxContainer/ReturnButton"):
		$UI/EndMatchPanel/VBoxContainer/ReturnButton.pressed.connect(_on_return_to_menu)
	
	# Initialisation du système de succès pour chaque joueur
	achievements_p1 = Achievements.new()
	achievements_p2 = Achievements.new()
	add_child(achievements_p1)
	add_child(achievements_p2)
	
	# Si un succès est débloqué, je lance la fonction d'affichage
	achievements_p1.achievement_unlocked.connect(_on_achievement_unlocked_p1)
	achievements_p2.achievement_unlocked.connect(_on_achievement_unlocked_p2)
	
	# J'attends une frame pour être sûr que tout est chargé avant de lancer le match
	await get_tree().process_frame
	start_kickoff()

# Gestion de la touche Pause
func _input(event):
	if event.is_action_pressed("pause") and not match_ended:
		toggle_pause()

func toggle_pause():
	var car1 = $UI/SplitScreenContainer/Player1Container/Player1Viewport/Car
	var car2 = $UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2
	is_paused = !is_paused
	
	# Je fige le jeu complet avec get_tree().paused
	if is_paused:
		get_tree().paused = true
		pause_panel.visible = true
		car1.inputs_enabled = false
		car2.inputs_enabled = false
	else:
		get_tree().paused = false
		pause_panel.visible = false
		car1.inputs_enabled = true # Les touches marchent à nouveau
		car2.inputs_enabled = true

func _process(delta):
	if not match_ended:
		# Je fais défiler le chronomètre
		time_remaining -= delta
		
		# Si le temps est écoulé, je termine le match
		if time_remaining <= 0:
			time_remaining = 0
			match_ended = true
			end_match()
		
		update_timer_display()
		update_speed_displays()
		
		# Je vérifie qui gagne pour le succès "Remontada" (Comeback)
		var left = $Arena.score_left
		var right = $Arena.score_right
		if left < right:
			achievements_p1.set_was_losing()
		elif right < left:
			achievements_p2.set_was_losing()

# Mise à jour des compteurs de vitesse
func update_speed_displays():
	var car1 = $UI/SplitScreenContainer/Player1Container/Player1Viewport/Car
	var car2 = $UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2
	
	# Conversion m/s vers km/h (* 3.6)
	var speed1 = car1.linear_velocity.length() * 3.6
	var speed2 = car2.linear_velocity.length() * 3.6
	
	# Je mets à jour les stats pour les trophées de vitesse
	achievements_p1.update_max_speed(speed1)
	achievements_p2.update_max_speed(speed2)
	
	# Affichage du texte
	speed_label1.text = "%d km/h" % int(speed1)
	speed_label2.text = "%d km/h" % int(speed2)
	
	# Changement de couleur selon la vitesse (Blanc -> Jaune -> Rouge)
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

# Quand un but est marqué
func _on_goal_scored(team):
	# Je cache le ballon tout de suite
	ball.visible = false
	ball.freeze = true
	ball.linear_velocity = Vector3.ZERO
	
	if goal_sound:
		goal_sound.play()
	
	# Je donne le but au bon joueur pour les stats
	if team == "left":
		achievements_p1.add_goal()
	else:
		achievements_p2.add_goal()
	
	update_score_display()
	
	# Je lance l'animation "GOAL!" et j'attends qu'elle finisse
	await play_goal_animation(team)
	
	# Petite pause dramatique
	await get_tree().create_timer(1.0).timeout
	
	# Si le match continue, on relance un engagement (Kickoff)
	if not match_ended:
		start_kickoff()

# Fonctions pour afficher les popups de succès (Rouge ou Bleu)
func _on_achievement_unlocked_p1(nom: String, description: String, icon: String):
	show_achievement_popup(nom, description, icon, Color(1, 0.2, 0))

func _on_achievement_unlocked_p2(nom: String, description: String, icon: String):
	show_achievement_popup(nom, description, icon, Color(0, 0.4, 1))

# Création dynamique du popup de succès
func show_achievement_popup(achievement_name: String, description: String, icon: String, color: Color):
	var popup = Panel.new()
	popup.custom_minimum_size = Vector2(400, 120)
	popup.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	popup.position = Vector2(-420, -140)
	
	# Création de la mise en page (VBox et HBox)
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 5)
	popup.add_child(vbox)
	
	# Titre "OBJECTIF DÉBLOQUÉ"
	var title = Label.new()
	title.text = "🏆 OBJECTIF DÉBLOQUÉ!"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1, 0.8, 0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)
	
	# Ligne avec l'icône et le nom du succès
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
	
	# Description en bas
	var desc_label = Label.new()
	desc_label.text = description
	desc_label.add_theme_font_size_override("font_size", 14)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(desc_label)
	
	$UI.add_child(popup)
	
	# Animation d'entrée (glissement)
	popup.modulate.a = 0
	popup.position.x += 50
	
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "modulate:a", 1.0, 0.3)
	tween.tween_property(popup, "position:x", -420, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# On attend 3 secondes puis on fait disparaitre
	await get_tree().create_timer(3.0).timeout
	tween = create_tween()
	tween.tween_property(popup, "modulate:a", 0.0, 0.3)
	tween.tween_property(popup, "position:x", -470, 0.3)
	await tween.finished
	popup.queue_free()

# Remise à zéro des positions (appelé par l'arène)
func _on_reset_positions():
	var car1 = $UI/SplitScreenContainer/Player1Container/Player1Viewport/Car
	var car2 = $UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2
	
	car1.global_position = car1_start_position
	car1.rotation = car1_start_rotation
	# On arrête net la voiture (vitesse à zéro)
	car1.linear_velocity = Vector3.ZERO
	car1.angular_velocity = Vector3.ZERO
	
	car2.global_position = car2_start_position
	car2.rotation = car2_start_rotation
	car2.linear_velocity = Vector3.ZERO
	car2.angular_velocity = Vector3.ZERO

# Mise à jour du texte du score (Ex: "2 - 1")
func update_score_display():
	var left = $Arena.score_left
	var right = $Arena.score_right
	score_label.text = "%d - %d" % [left, right]

# Mise à jour du chrono (Ex: "4:59")
func update_timer_display():
	var minutes = int(time_remaining) / 60.0
	var seconds = int(time_remaining) % 60
	timer_label.text = "%d:%02d" % [minutes, seconds]
	
	# Texte en rouge si il reste moins de 30 secondes !
	if time_remaining <= 30:
		timer_label.add_theme_color_override("font_color", Color.RED)
	else:
		timer_label.add_theme_color_override("font_color", Color.WHITE)

# Mise à jour des barres de boost
func _on_boost_changed_p1(value):
	boost_bar.value = value

func _on_boost_changed_p2(value):
	boost_bar2.value = value

# Animation complexe du texte "GOAL!"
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
	
	# Animation avec Tween (Zoom in, rebond, Zoom out)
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

# Petit effet de tremblement sur le score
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

# Fin du match
func end_match():
	print("Match terminé!")
	
	if ambience_sound:
		ambience_sound.stop()
		
	var left = $Arena.score_left
	var right = $Arena.score_right
	
	# On désactive complètement les voitures
	$UI/SplitScreenContainer/Player1Container/Player1Viewport/Car.set_physics_process(false)
	$UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2.set_physics_process(false)
	
	# On valide les objectifs de fin (Victoire/Défaite)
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

# Génération dynamique du panneau de fin avec la liste des objectifs
func show_end_panel_with_achievements(winner_text: String, winner_color: Color, score_left: int, score_right: int):
	var winner_label = $UI/EndMatchPanel/VBoxContainer/WinnerLabel
	var score_final = $UI/EndMatchPanel/VBoxContainer/ScoreLabel
	var return_btn = $UI/EndMatchPanel/VBoxContainer/ReturnButton
	var vbox = $UI/EndMatchPanel/VBoxContainer
	
	$UI/ScoreLabel.visible = false
	
	# Nettoyage
	for child in vbox.get_children():
		if child != winner_label and child != score_final and child != return_btn:
			child.queue_free()
	
	winner_label.text = winner_text
	winner_label.add_theme_color_override("font_color", winner_color)
	score_final.text = "Score Final\n%d - %d" % [score_left, score_right]
	
	# Création du panneau déroulant pour les objectifs
	var achievements_scroll = ScrollContainer.new()
	achievements_scroll.custom_minimum_size = Vector2(800, 400)
	vbox.add_child(achievements_scroll)
	vbox.move_child(achievements_scroll, 2)
	
	var achievements_container = VBoxContainer.new()
	achievements_scroll.add_child(achievements_container)
	
	var title = Label.new()
	title.text = "🏆 OBJECTIFS DU MATCH"
	title.add_theme_font_size_override("font_size", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	achievements_container.add_child(title)
	
	# Calcul de progression
	var total_unlocked = achievements_p1.get_unlocked_count() + achievements_p2.get_unlocked_count()
	var total_possible = achievements_p1.get_total_count() * 2
	
	var progress = Label.new()
	progress.text = "Débloqués ce match: %d/%d" % [total_unlocked, total_possible]
	progress.add_theme_font_size_override("font_size", 18)
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	achievements_container.add_child(progress)
	
	# Affichage des objectifs pour chaque joueur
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
		
		# Grille d'affichage
		var grid = GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 20)
		grid.add_theme_constant_override("v_separation", 10)
		achievements_container.add_child(grid)
		
		# Boucle sur chaque objectif pour créer une "carte" visuelle
		for achievement_id in player_achievements.achievements.keys():
			var achievement = player_achievements.achievements[achievement_id]
			var panel = Panel.new()
			panel.custom_minimum_size = Vector2(350, 80)
			
			var hbox = HBoxContainer.new()
			hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
			hbox.add_theme_constant_override("separation", 15)
			panel.add_child(hbox)
			
			var icon = Label.new()
			icon.text = achievement["icon"]
			icon.add_theme_font_size_override("font_size", 40)
			hbox.add_child(icon)
			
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
			
			# Indicateur visuel (Cadenas ou Validé)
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

# Le compte à rebours (Kickoff)
func start_kickoff():
	var car1 = $UI/SplitScreenContainer/Player1Container/Player1Viewport/Car
	var car2 = $UI/SplitScreenContainer/Player2Container/Player2Viewport/Car2
	
	# 1. Je coupe les inputs et je fige la physique pour que personne ne triche
	car1.inputs_enabled = false
	car2.inputs_enabled = false
	car1.freeze = true
	car2.freeze = true
	
	ball.visible = false
	ball.freeze = true
	
	# 2. Je remets tout le monde au point de départ
	$Arena.reset_all()
	
	# Sécurité : je force la vitesse à zéro
	car1.linear_velocity = Vector3.ZERO
	car1.angular_velocity = Vector3.ZERO
	car2.linear_velocity = Vector3.ZERO
	car2.angular_velocity = Vector3.ZERO
	
	# 3. Animation du décompte
	countdown_label.visible = true
	var counts = ["3", "2", "1", "GO!"]
	
	for text in counts:
		countdown_label.text = text
		# Si c'est "GO!", le match commence !
		if text == "GO!":
			ball.visible = true   # Le ballon apparait
			ball.freeze = false   # Il tombe
			countdown_label.visible = false
			car1.freeze = false   # Les voitures peuvent bouger
			car2.freeze = false
			car1.inputs_enabled = true # Les touches marchent à nouveau
			car2.inputs_enabled = true
		
		if not is_inside_tree(): return 
		await get_tree().create_timer(1.0).timeout
