extends RigidBody3D
class_name Enemy

# This class is extended by specific enemy scripts
# and contains shared things like health, attack handling, etc
# Try to keep this class modular and extensible

enum EnemyState {
	IDLE,
	WANDERING,
	TRACKING,
	ATTACKING,
	RETREATING
}

@export var health: float = 100.0
@export var attack_damage = 1
# Time in seconds between attacks
@export var attack_speed = 1.0
@export var attack_range = 3.0
@export var track_range = 15.0

@export var movement_speed = 3.0

@export var state: EnemyState = EnemyState.IDLE

var attack_ready = true

var is_grounded = false

func _physics_process(delta: float) -> void:
	state_machine_process(delta)
	if attack_ready:
		try_attack()

func try_attack() -> bool:
	# default behavior: attacks the first boid it finds in range.
	# subclasses can override this
	if Global.flock: for n in Global.flock.all_boids:
		# Skip boids that are already dying
		if n.death_queued:
			continue
		if n.global_position.distance_to(self.global_position) <= attack_range:
			attack(n)
			return true
	return false
	
# AVOID MODIFYING THIS HELPER FUNCTION. Change attack_function_instead
func attack(target: Node3D):
	attack_ready = false
	# call the attack behavior defined by the subclass inheriting this class
	attack_function(target)
	
	# handle cooldown
	await get_tree().create_timer(attack_speed).timeout
	attack_ready = true

func attack_function(target: Node3D) -> bool:
	# override this function in the subclass
	return false

func take_damage(amount: int):
	health -= amount
	if health <= 0:
		Global.AddScore(100)
		queue_free()

# a function for the state machine that is run in physics_process
func state_machine_process(delta: float):
	match state:
		EnemyState.ATTACKING:
			if attack_ready:
				try_attack()

func set_state(state: EnemyState):
	self.state = state
	match state:
		_:
			pass
