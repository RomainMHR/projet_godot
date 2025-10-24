extends Control

@onready var menu_container = $MenuContainer
@onready var match_duration_panel = $MatchDurationPanel

var selected_duration := 300.0

func _ready():
	# Connecter les signaux
	$MenuContainer/PlayButton.pressed.connect(_on_play_pressed)
	$MenuContainer/OptionsButton.pressed.connect(_on_options_pressed)
	$MenuContainer/QuitButton.pressed.connect(_on_quit_pressed)
	
	$MatchDurationPanel/VBoxContainer/Button1Min.pressed.connect(_on_duration_selected.bind(60.0))
	$MatchDurationPanel/VBoxContainer/Button3Min.pressed.connect(_on_duration_selected.bind(180.0))
	$MatchDurationPanel/VBoxContainer/Button5Min.pressed.connect(_on_duration_selected.bind(300.0))
	$MatchDurationPanel/VBoxContainer/BackButton.pressed.connect(_on_back_pressed)
	
	# Animation d'entrée
	menu_container.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(menu_container, "modulate:a", 1.0, 0.5)

func _on_play_pressed():
	# Animation de transition
	var tween = create_tween()
	tween.tween_property(menu_container, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): 
		menu_container.visible = false
		match_duration_panel.visible = true
		match_duration_panel.modulate.a = 0
	)
	tween.tween_property(match_duration_panel, "modulate:a", 1.0, 0.3)

func _on_duration_selected(duration: float):
	selected_duration = duration
	GlobalSettings.match_duration = selected_duration
	
	# Transition vers le jeu
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): get_tree().change_scene_to_file("res://racine.tscn"))

func _on_options_pressed():
	print("Options - à implémenter")

func _on_quit_pressed():
	get_tree().quit()

func _on_back_pressed():
	var tween = create_tween()
	tween.tween_property(match_duration_panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func():
		match_duration_panel.visible = false
		menu_container.visible = true
		menu_container.modulate.a = 0
	)
	tween.tween_property(menu_container, "modulate:a", 1.0, 0.3)
