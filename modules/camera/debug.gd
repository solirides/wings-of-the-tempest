extends Node

@onready var camera_node = get_parent()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_spawn"):
		
		var seagull = load("res://modules/enemy/seagull.tscn")
		var instance = seagull.instantiate()
		var pos = Global.flock.get_cursor_pos()
		get_tree().root.add_child(instance)
		instance.global_position = pos
