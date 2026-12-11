extends Control

@onready var hunger_container = $HungerBoxContainer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	self.visible = false
	
	await Global.main_nodes_ready;
	%NextLevel.disabled = not FileAccess.file_exists( Global.world.next_level );


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func update_stats():
	var label = $VBoxContainer/Stats
	label.text = "summary:\n"
	label.text += "score: %s\n" % Global.score_calc()
	label.text += "flock size: %s\n" % len(Global.flock.boids)
	#label.text += "something something"

func _quit_to_menu() -> void:
	Global.start_scene_change( "res://scenes/main_menu/main_menu.tscn" );

func _next_level() -> void:
	Global.hunger_icon_index += 1
	Global.start_scene_change( Global.world.next_level );
	
