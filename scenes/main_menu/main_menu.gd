extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Audio.play_music_track("a_honk_in_the_park", true)
	#Audio.play_music_track("not_music", true)
	$BackDrop.visible = false


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_start_pressed() -> void:
	Audio.play_sfx_track("test_sound_1")
	Global.hunger_icon_index = 0
	Global.start_scene_change("res://scenes/levels/level_1.tscn")


func _on_quit_pressed() -> void:
	Global.quit_game()
	#get_tree().quit()

func _on_options_pressed() -> void:
	$BackDrop.visible = true
	$OptionsMenu.visible = true

func _on_options_back_pressed() -> void:
	$BackDrop.visible = false
	$OptionsMenu.visible = false

func _on_credits_pressed() -> void:
	# release focus to avoid accidentally pressing the button again while the credits are playing
	get_viewport().gui_release_focus()
	$Credits.visible = true
	$Credits.start_credits()
