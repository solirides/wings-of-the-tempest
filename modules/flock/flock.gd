extends Node3D
class_name Flock

# Camera
@export var camera_controller: Node

# Hunger
@export var enable_hunger_effects = true
@export var max_hunger: float = 100.0
@export var current_hunger: float = max_hunger
@export var starve_rate: float = 0.08
@export var starve_death_interval: float = 15.0
@export var speed_penalty_interval: float = 0.1
@export var min_hunger_speed_penalty: float = 0.7

@export var water_depletion_rate: float = 0.5
@export var swooping_water_depletion_rate: float = 10
#@export var swooping_water_muliplier: float = 20.0
@export var coh_decrease_rate: float = 0.1
@export var align_decrease_rate: float = 0.1

@export var num_boids: int = 10
@export var spawn_radius: float = 10.0
@export var cursor: Node3D
@export var subflocks: Array[Flock] = []

@export var boid_properties: BoidProperties = BoidProperties.new()
@export var cursor_edge_margin: float = 12.0

@export var scatter_speed_bonus: float = 2.5
@export var scatter_hunger_penalty: float = 2.5
# only boids with movement controlled by the main flock, not subflocks
var boids: Array[Boid] = []
var flock_goal: Vector3
var land_goal: Vector3
var boid_scene = load("res://modules/flock/player_bird/player_bird.tscn")

# all boids including ones in subflocks
var all_boids: Array[Boid] = []

signal hunger_changed(current_hunger: float)

#hydrate or die-drate
#Water is a whole flock resource
const WATER_CAPACITY: float = 100.0
var hydration = WATER_CAPACITY

var hunger_modifier: StatModifier = StatModifier.new("hunger_penalty", 1, StatModifier.ModifierType.MULTIPLY)
var scatter_modifier: StatModifier = StatModifier.new("scatter_bonus", 1, StatModifier.ModifierType.MULTIPLY)


# Getter functions for water, one retrieves the exact water and the other
# retrieves the percent of the water capacity the flock is currently at
func get_hydration() -> float:
	return hydration

func get_hydration_percent() -> float:
	return hydration / WATER_CAPACITY

func add_hydration(amount:float):
	hydration += amount
	check_hydration_status()

func take_percent_hydration(take_percent: float) -> void:
	if (take_percent > 1.0 || take_percent < 0 || hydration <= 0):
		print("Invalid water argument or hydration has reached zero")
		return
	hydration -= take_percent * WATER_CAPACITY
	check_hydration_status()

func give_percent_hydration(give_percent: float) -> void:
	if (give_percent < 0 || give_percent > 1):
		print("Invalid water argument")
		return
	hydration += give_percent * WATER_CAPACITY
	check_hydration_status()

func give_proportional_hydration(boids_num: int, proportion: float) -> void:
	hydration += proportion * WATER_CAPACITY * boids_num / len(all_boids)
	check_hydration_status()

func check_hydration_status() -> void:
	if (hydration <= 0):
		hydration = 0
		#health_reached_zero.emit()
	elif (hydration >= WATER_CAPACITY):
		hydration = WATER_CAPACITY

#This is such a JANK way of doing this but...

func _ready() -> void:
	global_position.y = boid_properties.flockMaxHeight
	boid_properties.speed.add_modifier(hunger_modifier) 
	boid_properties.speed.add_modifier(scatter_modifier) 


#Use this to handle any button presses which would change the state of the boids... for now, I'm thinking scatter mode and landing
func _unhandled_input(event: InputEvent) -> void:
	# TODO: move input stuff here, make it not conflict with UI input
	pass

func handle_repel_request(state: bool = (boid_properties.flock_state != BoidProperties.FLOCK_STATE.SCATTERING)) -> void:
	if boid_properties.flock_state == BoidProperties.FLOCK_STATE.SWOOPING:
		print("You cannot scatter while the boids are swooping/landed!")
		return
	
	if state:
		if boid_properties.flock_state == BoidProperties.FLOCK_STATE.SCATTERING:
			return
		boid_properties.flock_state = BoidProperties.FLOCK_STATE.SCATTERING
		boid_properties.speed.change_modifier("scatter bonus", scatter_speed_bonus)
		starve_rate *= scatter_hunger_penalty;
		Global.camera.shaders.change_vignette_color(Color(1,1,1,1))
		Global.camera.shaders.enable_vignette(true)
	else:
		if boid_properties.flock_state != BoidProperties.FLOCK_STATE.SCATTERING:
			return
		
		boid_properties.is_fleeing = false
		#boid_properties.flee_timer = 0.0
		boid_properties.flee_direction = Vector3.ZERO
		boid_properties.flock_state = BoidProperties.FLOCK_STATE.FLYING
		boid_properties.speed.change_modifier("scatter bonus", 1/scatter_speed_bonus)
		starve_rate /= scatter_hunger_penalty;
		
		Global.camera.shaders.enable_vignette(false)
		

	print("I'm changing scatter states")

func handle_swoop_request(should_swoop: bool) -> void:
	var is_flying: bool = (boid_properties.flock_state == BoidProperties.FLOCK_STATE.FLYING || 
		boid_properties.flock_state == BoidProperties.FLOCK_STATE.SCATTERING )
	
	if should_swoop:
		if !is_flying:
			return
		if boid_properties.flock_state == BoidProperties.FLOCK_STATE.SCATTERING:
			# disable scattering before swooping
			handle_repel_request(false)
		print("The boids are supposed to land now.")
		Audio.play_sfx_track("swoop")
		Global.camera.shaders.change_vignette_color(Color(0,0,0,1))
		Global.camera.shaders.enable_vignette(true)
		
		boid_properties.flock_state = BoidProperties.FLOCK_STATE.SWOOPING
		land_goal = flock_goal
	else:
		if boid_properties.flock_state != BoidProperties.FLOCK_STATE.SWOOPING:
			return
		global_position.y = boid_properties.flockMaxHeight
		Global.camera.shaders.enable_vignette(false)
		print("RISE FROM YOUR GRAVES!!!!! EHEHEHEHEHEH")
		boid_properties.flock_state = BoidProperties.FLOCK_STATE.FLYING


func flock_landed() -> void:
	var query_position := get_cursor_pos()
	var above_chunk: Chunk = Chunk.get_chunk_containing_global_position( query_position );
	#print("I am constantly look for the ground.")
	
	#If the above_chunk.global_position is null, throws you out by setting boid_properties.flockIsFlying == true
	if !is_instance_valid(above_chunk) :
		# abort swooping
		handle_swoop_request(false)
		#boid_properties.flockIsFlying = true
		#boid_properties.flockIsLanded = false
		print("Failed to land at position: ", global_position )
		return
	
	if above_chunk.is_height_accessible_global(Vector2(query_position.x, query_position.z)):
		global_position.y = above_chunk.get_height_global(above_chunk.heightmap_accessibility, Vector2(query_position.x, query_position.z))
	else:
		# set flock state to flying via function so no logic is skipped
		handle_swoop_request(false)
		#boid_properties.flock_state = BoidProperties.FLOCK_STATE.FLYING

func _process(delta: float) -> void:
	#this allows for the boid's main goal to be updated later on. Maybe for a better flock split system??????
	#This IS not perfect, if I want the boids to split into subflocks, I need to give them functionality to do so... in their OWN script!
	update_cursor()

func update_cursor():
	
	if Global.end_screen_triggered:
		flock_goal = Vector3.FORWARD * 9999;
		if cursor: 
			cursor.hide();
		return;
	
	flock_goal = get_cursor_pos()
	#global_position = get_cursor_pos()
	if cursor:
		cursor.global_position = get_cursor_pos()

func _physics_process(delta: float) -> void:
	match boid_properties.flock_state:
		BoidProperties.FLOCK_STATE.SWOOPING:
			add_hydration(-delta * swooping_water_depletion_rate)
			flock_landed()
		BoidProperties.FLOCK_STATE.FLYING, BoidProperties.FLOCK_STATE.SCATTERING:
			add_hydration(-delta * water_depletion_rate)
			var cohesion_mult = lerp(0.5, 1.0,  hydration / WATER_CAPACITY)
			var alignment_mult = lerp(0.5, 1.0,  hydration / WATER_CAPACITY)
			boid_properties.cohesion_weight.value = boid_properties.cohesion_weight.base_value * cohesion_mult
			boid_properties.alignment_weight.value = boid_properties.alignment_weight.value * alignment_mult
	
	if enable_hunger_effects:
		process_hunger(delta)

func process_hunger(delta: float):
	#print("process hunger")
	# note to others: allow hunger to go negative to allow death by starvation effects
	current_hunger = current_hunger - starve_rate * all_boids.size() * delta
	if current_hunger > 0:
		if current_hunger < 90.0:
			for boid in all_boids:
				var new_speed_mult = lerp(min_hunger_speed_penalty, 1.0, current_hunger / max_hunger)
				#hunger_modifier.modifier_value = new_speed_mult
				#var modifier = boid_properties.speed.get_modifier("hunger_penalty")
				#if modifier:
					#modifier.modifier_value = new_speed_mult
					#boid_properties.speed.update_value()
				boid_properties.speed.change_modifier("hunger_penalty", new_speed_mult)
		else:
			hunger_modifier.modifier_value = 1
		
	#kill birds of starvation periodically
	if current_hunger < -starve_death_interval:
		print("starved")
		current_hunger = 0.0
		if len(all_boids) > 0:
			all_boids[0].kill_boid()

func eat(value: float) -> void:
	if (current_hunger < 0.0):
		current_hunger = 0.0

	
	boid_properties.speed.value += value * speed_penalty_interval
	#this line does imply that you can get a speed boost
	#beyond your default speed value, but that will
	#be corrected in the _process function
	current_hunger = min(current_hunger + value, max_hunger)
	hunger_changed.emit(current_hunger)
	Global.AddScore(200)
	
func get_mouse_world_position(camera: Camera3D) -> Vector3:
	var mouse_pos := get_viewport().get_mouse_position()

	var ray_origin := camera.project_ray_origin(mouse_pos)
	var ray_direction := camera.project_ray_normal(mouse_pos)
	
	var flock_x := global_position.x
	var flock_z := global_position.z
	var flock_y := global_position.y
	
	if abs(ray_direction.y) < 0.0001:
		return ray_origin
	
	var t = (flock_y - ray_origin.y) / ray_direction.y
	return ray_origin + ray_direction * t
	
func clamp_cursor_to_terrain(pos: Vector3) -> Vector3:
	if Chunk.all.is_empty():
		return pos
	var chunk: Chunk = Chunk.all[0]
	var min_x: float = chunk.global_position.x + cursor_edge_margin
	var max_x: float = chunk.global_position.x + chunk.get_global_size().x - cursor_edge_margin
	pos.x = clampf(pos.x, min_x, max_x)
	return pos

#This should send the position of the mouse to anything that needs it, without having to send for the camera.
func get_cursor_pos() -> Vector3 :
	return clamp_cursor_to_terrain(get_mouse_world_position(camera_controller.camera_node))

func get_center_of_mass(nodes: Array = boids) -> Vector3:
	if nodes.is_empty():
		return Vector3.ZERO
	
	var total_position := Vector3.ZERO
	for n in nodes:
		if !is_instance_valid(n):
			continue
		total_position += n.global_position
		
	return total_position / float(nodes.size())

func _on_boid_death(boid: Node, pos: Vector3):
	# the boid gets deleted in like one frame so idk if this var is useful
	Global.camera.shake.shake()

func remove_boid(boid: Boid):
	#print(len(all_boids))
	#print("removed boid %s from flock %s " % [boid, self])
	boids.erase(boid)
	all_boids.erase(boid)
	print(len(all_boids))
	#print("%s removed from %s" % [boid, boids])
	#print("%s removed from %s" % [boid, all_boids])

func transfer_boids_to_flock(flock: Flock):
	# use a copy of the array becase the BOIDS WILL BE DELETED FROM all_boids IN THE LOOP
	var boid_references = all_boids.duplicate()
	#print(boid_references)
	for boid in boid_references:
		#print("transferring boid %s" % boid)
		boid.transfer_to_flock(flock)

func teleport_flock(target_position: Vector3) -> void:
	var displacement = target_position - get_center_of_mass()
	for boid in all_boids:
		boid.global_position += displacement
