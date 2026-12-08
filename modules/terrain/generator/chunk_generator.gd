extends Node3D
class_name ChunkGenerator

@export var tracked_node: Node3D:
	set( value ):
		if value and value.has_signal( "moved" ):
			value.moved.connect( _tracked_node_moved, CONNECT_APPEND_SOURCE_OBJECT  );
		if not value and value.has_signal( "moved" ) and value.moved.is_connected( _tracked_node_moved ):
			value.moved.disconnect( _tracked_node_moved );
		tracked_node = value;
@export var tracking_buffer: float;

@export var max_chunks: int = 6;

@export var library: ChunkLibrary;
@export var direction: Vector3;

var current_state: ChunkGenState;



func pick_chunk_def( state: ChunkGenState ) -> ChunkDefinition:
	assert( library, "ChunkGenerator is missing ChunkLibrary" );
	return library.pick( state );

func get_state_chunk_position( state: ChunkGenState ) -> Vector3:
	return library.get_chunk_global_size() * ( state.chunk_index * direction + Vector3.ZERO.min( direction.sign() ) );

func create_chunk( state: ChunkGenState ) -> void:
	
	var chunk_def: = pick_chunk_def( state );
	
	# Create chunk in world
	var chunk: = Chunk.new();
	add_child( chunk );
	chunk.set_terrain_material( library.terrain_material );
	chunk.position = get_state_chunk_position( state );
	chunk.create( chunk_def, state, library.get_decorator_set( state ) );
	
	# Increment state ASAP
	state._increment();
	
	# Remove old chunks
	if Chunk.all.size() > max_chunks:
		Chunk.all.pop_front().queue_free();



func _ready() -> void:
	
	#Initialize state, with Time used as random seed
	@warning_ignore("narrowing_conversion")
	current_state = ChunkGenState.new( Time.get_unix_time_from_system(), library.terrain_sampler );

func _tracked_node_moved( node: Node3D ) -> void:
	
	assert( library.get_chunk_global_size() != Vector3.ZERO, "Cannot track node while chunk size is zero" );
	
	while ( node.position * direction ).length() + tracking_buffer > get_state_chunk_position( current_state ).length():
		create_chunk( current_state );
