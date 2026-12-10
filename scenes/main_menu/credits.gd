extends Control

@onready var content = $Content

var scrolling = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	content.position.y = get_viewport().get_visible_rect().size.y
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if scrolling:
		content.position.y -= delta * 60

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		self.visible = false
		

func start_credits():
	content.position.y = get_viewport().get_visible_rect().size.y
	scrolling = true
	
