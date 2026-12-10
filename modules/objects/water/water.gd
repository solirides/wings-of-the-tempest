extends Area3D

@export var water_replenish_rate : float = 0.08

func _ready() -> void:
	var chunk = Chunk.get_chunk_containing_global_position( global_position );
	if chunk:
		var size: = chunk.get_global_size();
		%Mesh.mesh.size = Vector2( size.x, size.z );
		%Mesh.mesh.center_offset = size * Vector3( 0.5, 0, 0.5 );
		%Mesh.mesh.subdivide_width = max( 0, size.x - 1 );
		%Mesh.mesh.subdivide_depth = max( 0, size.z - 1 );
		#%Collision.shape.map_width = size.x + 1;
		#%Collision.shape.map_depth = size.z + 1;
		
		%Collision.shape.size = size

func _physics_process(delta: float) -> void:
	for n in get_overlapping_bodies():
		if n is Boid:
			# refill hydration
			n.flock.give_proportional_hydration(1, water_replenish_rate * delta)
			#n.flock.add_hydration(delta * n.flock.water_depletion_rate *  n.flock.swooping_water_muliplier)
