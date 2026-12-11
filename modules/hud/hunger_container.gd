extends HBoxContainer

@export var icon_textures: Array[Texture2D] = []
@export var bar_textures: Array[Texture2D] = []

@onready var icon: NinePatchRect = $NinePatchRect
@onready var bar: TextureProgressBar = $HungerBar

var current_index: int = 0
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	current_index = Global.hunger_icon_index
	icon.texture = icon_textures[current_index]
	bar.texture_progress = bar_textures[current_index]


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func next_icon() -> void:
	current_index = (current_index + 1) % icon_textures.size()
	icon.texture = icon_textures[current_index]
	bar.texture_progress = bar_textures[current_index]
