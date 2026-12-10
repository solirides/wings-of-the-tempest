extends Area3D

@export var water_replenish_rate : float = 0.25

func _ready() -> void:
	var chunk = Chunk.get_chunk_containing_global_position( global_position );
	if chunk:
		var size: = chunk.get_global_size();
		self.global_position = chunk.global_position + size * Vector3( 0.5, 0, 0.5 )
		%Mesh.mesh.size = Vector2( size.x, size.z );
		#%Mesh.mesh.center_offset = size * Vector3( 0.5, 0, 0.5 );
		%Mesh.mesh.subdivide_width = max( 0, size.x - 1 );
		%Mesh.mesh.subdivide_depth = max( 0, size.z - 1 );
		#%Collision.shape.map_width = size.x + 1;
		#%Collision.shape.map_depth = size.z + 1;
		
		%Collision.shape.size.x = size.x
		%Collision.shape.size.z = size.z

func _physics_process(delta: float) -> void:
	
	
	for n in get_overlapping_bodies():
		if n is Boid:
			var above_chunk = Chunk.get_chunk_containing_global_position(n.global_position)
			if !is_instance_valid(above_chunk):
				return
			var relative_position: Vector3 = n.global_position - n.global_position
			var horizontal := Vector2(relative_position.x, relative_position.z)
			if above_chunk.is_height_accessible(horizontal):
				var terrain_height = above_chunk.global_position.y + above_chunk.get_height(above_chunk.heightmap_accessibility, horizontal)
				if terrain_height <= -6:
					# refill hydration
					n.flock.give_proportional_hydration(1, water_replenish_rate * delta)
					#n.flock.add_hydration(delta * n.flock.water_depletion_rate *  n.flock.swooping_water_muliplier)
