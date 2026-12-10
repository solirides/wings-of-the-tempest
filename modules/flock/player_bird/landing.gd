extends Node3D
class_name Landing

enum STATE {FLYING, LANDING, LANDED, RISING}
enum landedSTATE {MOVE, STOP}

# Multiplier for additional speed gained from swooping. Zero means no horizontal speed change.
@export var landing_speed_mult:float = 0.75
@export var rising_speed_mult:float = 0.3

var current_state : STATE = STATE.FLYING
var groundedState : landedSTATE = landedSTATE.MOVE
@onready var boid : Boid = get_parent()
@onready var model = boid.get_node("BirdModel")
@onready var hitbox = boid.get_node("CollisionShape3D")

var last_flock_state = BoidProperties.FLOCK_STATE.FLYING

func _physics_process(delta: float) -> void:
	if boid == null:
		queue_free()
		return
	if boid.death_queued:
		return
	match boid.properties.flock_state:
		BoidProperties.FLOCK_STATE.FLYING:
			if last_flock_state == BoidProperties.FLOCK_STATE.SWOOPING:
				# TODO: replace with StatModifier
				
				#boid.properties.speed.value = 15
				#boid.properties.min_speed.value = 5
				current_state = STATE.RISING
		BoidProperties.FLOCK_STATE.SWOOPING:
			if last_flock_state == BoidProperties.FLOCK_STATE.FLYING \
			or last_flock_state == BoidProperties.FLOCK_STATE.SCATTERING:
				current_state = STATE.LANDING
				#boid.linear_velocity = Vector3.ZERO
				#boid.angular_velocity = Vector3.ZERO
		_:
			# if scattering
			current_state = STATE.FLYING
	last_flock_state = boid.properties.flock_state
	#if boid.properties.flockIsLanded:
		#if current_state == STATE.FLYING:
			#current_state = STATE.LANDING
			#
	#if boid.properties.flockIsFlying:
		#if current_state == STATE.LANDED or current_state == STATE.LANDING:
			#boid.properties.speed.value = 15
			#boid.properties.min_speed.value = 5
			#current_state = STATE.RISING

	match current_state:
		STATE.FLYING:
			pass
		STATE.LANDING:
			landing(delta)
		STATE.LANDED:
			landed(delta)
		STATE.RISING:
			rising(delta)

func landing(delta: float) -> void:
	var euler := boid.global_basis.get_euler()
	euler.x = 0.0
	var reference_basis = Basis.from_euler(euler)
	var target_pitch_rad : float = deg_to_rad(boid.properties.landing_angle)
	var target_basis : Basis = reference_basis * Basis(Vector3.RIGHT, -target_pitch_rad)

	var weight = clampf(boid.properties.rotation_smoothness.value * delta, 0.0, 1.0)
	boid.global_basis = boid.global_basis.slerp(target_basis.orthonormalized(), weight).orthonormalized()
	
	#var new_angle : Basis = original_angle.rotated(original_angle.x.normalized(), -target_pitch_rad)
	#boid.global_basis = boid.global_basis.slerp(new_angle, boid.properties.rotation_smoothness.value * delta)
	
	# force the boids to accelerate forward in the direction they face
	var forward_dir = -boid.global_basis.z 
	boid.global_position += forward_dir * boid.properties.speed.value * landing_speed_mult * delta
	
	var terrain_height = touch_grass() 
	if boid.global_position.y <= (terrain_height + 0.1):
		current_state = STATE.LANDED
	
	#print("landing forward_dir %s " % forward_dir)
	#print("landing terrain_height %s " % terrain_height)
	#print("landing boid.global_position.y %s " % boid.global_position.y)
	
	
func rising(delta: float) -> void:
	var euler := boid.global_basis.get_euler()
	euler.x = 0.0
	var reference_basis = Basis.from_euler(euler)
	var target_pitch_rad : float = deg_to_rad(boid.properties.landing_angle)
	var target_basis : Basis = reference_basis * Basis(Vector3.RIGHT, target_pitch_rad)

	var weight = clampf(boid.properties.rotation_smoothness.value * delta, 0.0, 1.0)
	boid.global_basis = boid.global_basis.slerp(target_basis.orthonormalized(), weight).orthonormalized()
	
	
	# force the boids to accelerate forward in the direction they face
	var forward_dir = -boid.global_basis.z
	boid.global_position += forward_dir * boid.properties.speed.value * rising_speed_mult * delta
	boid.global_position.y += boid.properties.speed.value * 0.5 * delta
	
	if boid.global_position.y >= boid.properties.flockMaxHeight:
		current_state = STATE.FLYING
	
func landed(delta: float) -> void:
	#model.rotation.x = deg_to_rad(90) 
	#hitbox.rotation.x = deg_to_rad(90)
	
	boid.global_position.y = touch_grass()
	
	match groundedState:
		landedSTATE.MOVE:
			if boid.global_position.distance_to(boid.flock.flock_goal) > 5:
				pass
				# disable for now
				# replace with StatModifier if this functionality is needed
				#boid.properties.speed.value = 1
				#boid.properties.min_speed.value = 0.1
			else:
				groundedState = landedSTATE.STOP
		landedSTATE.STOP:
			if not is_any_boid_near_goal() :
				groundedState = landedSTATE.MOVE
			elif boid.global_position.distance_to(boid.flock.flock_goal) < 5 or stopped_boid_neighbors():
				# disable for now
				# replace with StatModifier if this functionality is needed
				#boid.properties.speed.value = 0
				#boid.properties.min_speed.value = 0
				# move_direction was removed from boid.gd
				# we might not need stop functionality
				#boid.move_direction = Vector3.ZERO
				boid.linear_velocity = Vector3.ZERO
			else:
				groundedState = landedSTATE.MOVE

#checks if any neighboring boids are stopped and then stops the boid.
func stopped_boid_neighbors() -> bool:
	for neighbor in boid.flock.boids: 
		if neighbor == boid:
			continue 
			
		var neighbor_landing = neighbor.get_node_or_null("Landing")
		if neighbor_landing and neighbor_landing.groundedState == landedSTATE.STOP:
			if boid.global_position.distance_to(neighbor.global_position) < 10:
				return true
	return false

# Checks if ANY boid in is within 5m of the boid_goal
func is_any_boid_near_goal() -> bool:
	for neighbor in boid.flock.boids:
		if neighbor.global_position.distance_to(boid.flock.flock_goal) < 5:
			return true
	return false

#helper function which updates the boids y-pos based on the terrain height.
func touch_grass() -> float:
	var above_chunk = Chunk.get_chunk_containing_global_position(boid.global_position)
	if !is_instance_valid(above_chunk):
		print("Failed to land at position: ", global_position)
		return boid.properties.flockMaxHeight 
	
	var relative_position: Vector3 = boid.global_position - above_chunk.global_position
	var horizontal := Vector2(relative_position.x, relative_position.z)
	
	if above_chunk.is_height_accessible(horizontal):
		var terrain_height = above_chunk.global_position.y + above_chunk.get_height(above_chunk.heightmap_accessibility, horizontal)
		return terrain_height
	
	return boid.properties.flockMaxHeight
