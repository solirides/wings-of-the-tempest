extends Control

@export var show_debug_text = false

@onready var hunger_bar: TextureProgressBar = %HungerBar
@onready var water_bar: TextureProgressBar = %WaterBar
@onready var end_screen = $LevelEndScreen
@onready var game_over_screen = $GameOverScreen
@onready var pause_menu = $PauseMenu
@onready var options_menu = $OptionsMenu
@onready var menu_backdrop = $MenuBackdrop
var active_menu: Control = null

var controls_label_timer: SceneTreeTimer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Global.hud = self
	# call Global.check_ready_nodes() once this ready function is finished
	connect("ready", Global.check_ready_nodes)
	# call _on_main_nodes_ready() when Global emits the signal
	Global.connect("main_nodes_ready", self._on_main_nodes_ready)
	
	Global.connect("game_paused", self._on_game_paused)
	
	end_screen.visible = false
	
	$DebugInfo.visible = show_debug_text && Global.dev_mode
	
	
	start_controls_label_flash()

func start_controls_label_flash():
	controls_label_timer = get_tree().create_timer(3)
	await controls_label_timer.timeout
	$DebugInfo/Controls.visible = false
	#controls_label_timer.timeout.connect()

func _on_main_nodes_ready():
	#print("on main nodes ready")
	connect_to_player(Global.flock)

func _physics_process(delta: float) -> void:
	if Global.flock:
		#print(Global.flock.current_hunger)
		hunger_bar.value = Global.flock.current_hunger
		water_bar.value = Global.flock.hydration
	update_debug_info()

func _input(event: InputEvent) -> void:
	pass

func connect_to_player(player: Node3D) -> void:
	player.hunger_changed.connect(_on_hunger_changed)

func _on_hunger_changed(current: float) -> void:
	# this only triggers when the flock eats something, not for passive starving
	pass
	#hunger_bar.value = current

func _on_game_paused(paused: bool) -> void:
	menu_backdrop.visible = paused
	pause_menu.visible = paused
	for n in [options_menu]:
		n.visible = false

func show_end_screen():
	end_screen.update_stats()
	end_screen.visible = true
	menu_backdrop.visible = true

func show_game_over_screen():
	# TODO: ADD STATS TO THE SCREEN
	game_over_screen.visible = true
	menu_backdrop.visible = true

func update_debug_info():
	$DebugInfo.text = ""
	var lines = []
	if Global.flock:
		lines.append("hunger: " + str(Global.flock.current_hunger))
		#print("hunger speed modifier: " + str(hunger_modifier.modifier_value))
		var mod = Global.flock.boid_properties.speed.get_modifier("hunger_penalty")
		if mod:
			lines.append("hunger speed modifier: " + str(Global.flock.boid_properties.speed.get_modifier("hunger_penalty").modifier_value))
		lines.append("speed: " + str(Global.flock.boid_properties.speed.value))
		lines.append("hydration: " + str(Global.flock.hydration))
		lines.append("BoidProperties.FLOCK_STATE.SCATTERING: " + str(Global.flock.boid_properties.flock_state == BoidProperties.FLOCK_STATE.SCATTERING))
		lines.append("BoidProperties.FLOCK_STATE: " + str(BoidProperties.FLOCK_STATE.find_key(Global.flock.boid_properties.flock_state)))
		lines.append("flock center of mass " + str(Global.flock.get_center_of_mass()))
	$DebugInfo.text = "\n".join(lines)


func _on_options_pressed() -> void:
	options_menu.visible = true
	pause_menu.visible = false


func _on_back_pressed() -> void:
	options_menu.visible = false
	pause_menu.visible = true
