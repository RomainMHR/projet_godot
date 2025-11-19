extends Control

@onready var menu_container = $MenuContainer
@onready var match_duration_panel = $MatchDurationPanel
@onready var options_panel = $OptionsPanel
@onready var menu_music = $MenuMusic  # Ajouter cette ligne

var selected_duration := 300.0

func _ready():
	# Menu principal
	$MenuContainer/PlayButton.pressed.connect(_on_play_pressed)
	$MenuContainer/OptionsButton.pressed.connect(_on_options_pressed)
	$MenuContainer/QuitButton.pressed.connect(_on_quit_pressed)
	
	# Durée du match
	$MatchDurationPanel/VBoxContainer/Button1Min.pressed.connect(_on_duration_selected.bind(60.0))
	$MatchDurationPanel/VBoxContainer/Button3Min.pressed.connect(_on_duration_selected.bind(180.0))
	$MatchDurationPanel/VBoxContainer/Button5Min.pressed.connect(_on_duration_selected.bind(300.0))
	$MatchDurationPanel/VBoxContainer/BackButton.pressed.connect(_on_back_from_duration)
	
	# Options
	$OptionsPanel/VBoxContainer/FullscreenCheck.toggled.connect(_on_fullscreen_toggled)
	$OptionsPanel/VBoxContainer/VolumeSlider.value_changed.connect(_on_volume_changed)
	$OptionsPanel/VBoxContainer/BackButton.pressed.connect(_on_back_from_options)
	
	# Charger les paramètres
	$OptionsPanel/VBoxContainer/FullscreenCheck.button_pressed = GlobalSettings.fullscreen
	$OptionsPanel/VBoxContainer/VolumeSlider.value = GlobalSettings.volume
	apply_settings()
	
	# Animation d'entrée
	menu_container.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(menu_container, "modulate:a", 1.0, 0.5)
	
	# Lancer la musique du menu
	menu_music.play()

func apply_settings():
	# Appliquer plein écran
	if GlobalSettings.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	
	# Appliquer volume
	AudioServer.set_bus_volume_db(0, linear_to_db(GlobalSettings.volume / 100.0))

func _on_play_pressed():
	var tween = create_tween()
	tween.tween_property(menu_container, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): 
		menu_container.visible = false
		match_duration_panel.visible = true
		match_duration_panel.modulate.a = 0
	)
	tween.tween_property(match_duration_panel, "modulate:a", 1.0, 0.3)

func _on_duration_selected(duration: float):
	GlobalSettings.match_duration = duration
	# S'assurer que la musique est arrêtée
	menu_music.stop()
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): get_tree().change_scene_to_file("res://racine.tscn"))

func _on_options_pressed():
	var tween = create_tween()
	tween.tween_property(menu_container, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func():
		menu_container.visible = false
		options_panel.visible = true
		options_panel.modulate.a = 0
	)
	tween.tween_property(options_panel, "modulate:a", 1.0, 0.3)

func _on_quit_pressed():
	get_tree().quit()

func _on_back_from_duration():
	var tween = create_tween()
	tween.tween_property(match_duration_panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func():
		match_duration_panel.visible = false
		menu_container.visible = true
		menu_container.modulate.a = 0
	)
	tween.tween_property(menu_container, "modulate:a", 1.0, 0.3)

func _on_back_from_options():
	var tween = create_tween()
	tween.tween_property(options_panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func():
		options_panel.visible = false
		menu_container.visible = true
		menu_container.modulate.a = 0
	)
	tween.tween_property(menu_container, "modulate:a", 1.0, 0.3)

func _on_fullscreen_toggled(toggled: bool):
	GlobalSettings.fullscreen = toggled
	if toggled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _on_volume_changed(value: float):
	GlobalSettings.volume = value
	AudioServer.set_bus_volume_db(0, linear_to_db(value / 100.0))
