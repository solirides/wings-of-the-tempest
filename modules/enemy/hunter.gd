extends Enemy # Controls hunter.tscn
# Constant variables with set data types
@export var windup_time: float = 0.8
@export var bullet_scene: PackedScene
# 0 aims at where the boid is now, 1 aims at where it will be when the arrow lands
@export var lead_amount: float = 1.0
# If true, aim at the most packed together boid instead of the nearest
@export var target_clusters: bool = true
# How close boids have to be to count as the same cluster
@export var cluster_radius: float = 3.0
# How fast the arrow flies, so close shots land sooner than far ones
@export var arrow_speed: float = 18.0
# Shortest and longest time an arrow can be in the air
@export var min_flight_time: float = 0.35
@export var max_flight_time: float = 0.9
# Aim freezes and the rod blinks this long before the shot, so players can dodge
@export var aim_lock_time: float = 0.35
# Seconds it takes the aim to catch up to the boid's real movement
@export var aim_smoothing: float = 0.15
# Fastest turn in radians per second the hunter will predict
@export var max_turn_rate: float = 3.0
# How often the hunter looks for a new target
@export var search_interval: float = 0.2

# Gets the arrowspawn once at the start
@onready var arrow_spawn: Marker3D = $ArrowSpawn
# The rod that points at the target right before the hunter fires
@onready var aim_indicator: MeshInstance3D = $AimIndicator

# The boid the hunter is aiming at while winding up
var current_target: Node3D = null
# The bullet being charged, it shows the dotted path before it fires
var charging_bullet = null
var is_winding_up:= false
# Seconds left before the shot fires
var windup_left: float = 0.0
# Seconds left before the hunter can aim again, this also stops when the game is paused
var cooldown_left: float = 0.0
# Seconds left before the next target search
var search_timer: float = 0.0
# Smoothed flat velocity of the target
var target_velocity: Vector3 = Vector3.ZERO
# How fast the target is turning, in radians per second
var target_turn_rate: float = 0.0
# Where the arrow will land and how long it takes to get there
var aim_point: Vector3
var shot_time: float = 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Hide the aim rod until the hunter starts aiming
	aim_indicator.visible = false
	is_grounded = true

func _physics_process(delta: float) -> void:
	cooldown_left -= delta
	# Count down the shot while aiming, this also stops when the game is paused
	if is_winding_up:
		windup_process(delta)
		return
	# Look for a boid in its range
	if attack_ready and cooldown_left <= 0.0:
		# Only search a few times a second instead of every frame
		search_timer -= delta
		if search_timer > 0.0:
			return
		search_timer = search_interval
		var target = find_target()
		if target:
			# call the attack handler defined in the Enemy class
			attack(target)

func windup_process(delta: float) -> void:
	# Keep following the boid until the aim locks
	if windup_left > aim_lock_time:
		# Swap to another boid if the old one died, left range, or hid
		if not is_valid_target(current_target):
			var new_target = find_target()
			if new_target == null:
				cancel_shot()
				return
			start_tracking(new_target)
		track_target(delta)
		update_aim()
	else:
		# Aim is locked, blink the rod as a last warning
		aim_indicator.visible = int(windup_left * 20.0) % 2 == 0
	windup_left -= delta
	if windup_left <= 0.0:
		fire_bullet()

func find_target() -> Node3D:
	# Pick the target the way the Inspector setting says
	if target_clusters:
		return find_cluster_target()
	return find_nearest_boid()

func find_cluster_target() -> Node3D:
	var boids = get_tree().get_nodes_in_group("boids")
	var range_sq := track_range * track_range
	var cluster_sq := cluster_radius * cluster_radius
	# Living boids only so dead ones aren't checked twice
	var alive: Array = []
	for boid in boids:
		if not boid.death_queued:
			alive.append(boid)
	var best: Node3D = null
	var best_count := -1
	for boid in alive:
		# Skip boids out of range
		if global_position.distance_squared_to(boid.global_position) > range_sq:
			continue
		# Count how many other boids are packed around this one
		var count := 0
		for other in alive:
			if other != boid and boid.global_position.distance_squared_to(other.global_position) <= cluster_sq:
				count += 1
		# Only raycast when this boid would beat the current best
		if count > best_count and has_line_of_sight(boid):
			best_count = count
			best = boid
	return best

func find_nearest_boid() -> Node3D:
	var boids = get_tree().get_nodes_in_group("boids")
	var nearest: Node3D = null
	var nearest_dist = track_range
	for boid in boids:
		# Skip dying, out of range, and hidden boids
		if not is_valid_target(boid):
			continue
		# Updates to the nearest boid
		var dist = global_position.distance_to(boid.global_position)
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = boid
	return nearest

func is_valid_target(boid) -> bool:
	# Gone or already dying
	if not is_instance_valid(boid) or boid.death_queued:
		return false
	# Out of range
	if global_position.distance_to(boid.global_position) > track_range:
		return false
	return has_line_of_sight(boid)

func attack_function(target: Node3D) -> bool:
	# Lock onto target
	start_tracking(target)
	is_winding_up = true
	cooldown_left = attack_speed
	windup_left = windup_time
	# Show the aim rod as a warning that a shot is coming
	aim_indicator.visible = true
	# Make the bullet now so its dotted path shows while charging
	if bullet_scene:
		charging_bullet = bullet_scene.instantiate()
		# Parent it to the hunter so it goes away if the hunter does
		add_child(charging_bullet)
	update_aim()
	return true

func start_tracking(target: Node3D) -> void:
	# Start the smoothed movement from the boid's current velocity
	current_target = target
	target_velocity = flat(target.linear_velocity)
	target_turn_rate = 0.0

func track_target(delta: float) -> void:
	# Smooth out the boid's jittery velocity
	var weight := 1.0 - exp(-delta / aim_smoothing)
	var new_velocity := target_velocity.lerp(flat(current_target.linear_velocity), weight)
	# Measure how fast the boid is turning
	if target_velocity.length() > 0.5 and new_velocity.length() > 0.5:
		var turn := target_velocity.signed_angle_to(new_velocity, Vector3.UP) / delta
		target_turn_rate = clampf(turn, -max_turn_rate, max_turn_rate)
	target_velocity = new_velocity

func predict_position(time: float) -> Vector3:
	var start := current_target.global_position
	var t := time * lead_amount
	var w := target_turn_rate
	# Flying straight
	if absf(w) < 0.05:
		return start + target_velocity * t
	# Follow the curve the boid is turning along
	var forward := target_velocity * (sin(w * t) / w)
	var sideways := Vector3.UP.cross(target_velocity) * ((1.0 - cos(w * t)) / w)
	return start + forward + sideways

func update_aim() -> void:
	# Guess flight time, then refine it with the predicted spot
	var from := arrow_spawn.global_position
	# Also lead by the time the aim stays locked before firing
	var locked_time := minf(windup_left, aim_lock_time)
	shot_time = get_flight_time(from.distance_to(current_target.global_position))
	aim_point = predict_position(locked_time + shot_time)
	shot_time = get_flight_time(from.distance_to(aim_point))
	aim_point = predict_position(locked_time + shot_time)
	face_target(aim_point)
	# Keep the dotted path lined up with the boid
	if is_instance_valid(charging_bullet):
		charging_bullet.flight_time = shot_time
		charging_bullet.aim(from, aim_point, current_target)

func get_flight_time(distance: float) -> float:
	return clampf(distance / arrow_speed, min_flight_time, max_flight_time)

func face_target(point: Vector3) -> void:
	# Turn left and right only so the hunter stays upright
	var flat_point := Vector3(point.x, global_position.y, point.z)
	if global_position.distance_squared_to(flat_point) > 0.001:
		look_at(flat_point, Vector3.UP)
	# Point the aim rod from the bow to the target
	var dir := point - arrow_spawn.global_position
	if dir.length_squared() > 0.001 and absf(dir.normalized().y) < 0.99:
		aim_indicator.global_position = arrow_spawn.global_position + dir.normalized()
		aim_indicator.look_at(point, Vector3.UP)

func fire_bullet() -> void:
	# Warning is over, hide the aim rod
	aim_indicator.visible = false
	is_winding_up = false
	if is_instance_valid(charging_bullet):
		# Put the bullet in the world so it stops following the hunter
		charging_bullet.reparent(get_tree().current_scene)
		charging_bullet.flight_time = shot_time
		# The boid may have died while the aim was locked
		var target = current_target if is_instance_valid(current_target) else null
		charging_bullet.launch(arrow_spawn.global_position, aim_point, target)
	charging_bullet = null
	current_target = null

func cancel_shot() -> void:
	# No boid to shoot, throw the charging bullet away
	aim_indicator.visible = false
	is_winding_up = false
	if is_instance_valid(charging_bullet):
		charging_bullet.queue_free()
	charging_bullet = null
	current_target = null

func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

func has_line_of_sight(target: Node3D) -> bool:
	# Ray from the bow to the boid, ignoring the hunter itself
	var query = PhysicsRayQueryParameters3D.create(arrow_spawn.global_position, target.global_position)
	query.exclude = [get_rid()]
	var hit = get_world_3d().direct_space_state.intersect_ray(query)
	# Clear if nothing is in the way or it hits a boid first
	return hit.is_empty() or hit.collider.is_in_group("boids")
