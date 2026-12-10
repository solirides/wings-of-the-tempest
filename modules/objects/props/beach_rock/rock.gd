extends MeshInstance3D

const rocks: Array[ Mesh ] = [
	preload( "res://assets/models/rock0.obj" ),
	preload( "res://assets/models/rock1.obj" ),
	#preload( "res://assets/models/rock2.obj" ),
];

func _ready() -> void:
	
	mesh = rocks.pick_random();
	
	rotate_y( randf() * 2 * PI );
	
	for i in 3:
		scale[i] *= randf_range( 0.8, 1.2 );
