extends Area3D

@export var water_replenish_rate : float = 0.25

func _ready() -> void:
	var chunk = Chunk.get_chunk_containing_global_position( global_position );
	if chunk:
		var size: = chunk.get_global_size();
		
		%Mesh.mesh.size = Vector2( size.x, size.z );
		#%Mesh.mesh.center_offset = size * Vector3( 0.5, 0, 0.5 );
		%Mesh.mesh.subdivide_width = max( 0, size.x - 1 );
		%Mesh.mesh.subdivide_depth = max( 0, size.z - 1 );
		
		%Collision.shape.size.x = size.x;
		%Collision.shape.size.z = size.z;
		%Collision.position = %Mesh.mesh.center_offset;
