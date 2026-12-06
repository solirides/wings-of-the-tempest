extends Node3D

@onready var anim_player = $AnimationPlayer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass
	#var anim_name = "Walk"
	#anim_player.play(anim_name)
	#var anim = anim_player.get_animation(anim_name)
	#anim.loop_mode = Animation.LOOP_LINEAR
	#anim_player.play(anim_name, -1, 1.0)
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func play_anim(anim_name: String):
	anim_player.play(anim_name, -1, 1.0)
