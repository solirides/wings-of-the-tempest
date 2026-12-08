@tool
extends ChunkDecTreeSingle
class_name ChunkLibrary

const SYNCHRONIZED_PROPERTIES: PackedStringArray = [ 
	"terrain_size", 
	"terrain_scale", 
	"terrain_decorator_height", 
	"terrain_accessible_height" 
];

@export var terrain_material: Material;
@export var terrain_sampler: ChunkTerrainSampler;
@export var terrain_decorators: Dictionary[ ChunkObject, int ];

@export_group( "Chunk Properties" )
@export var terrain_size: Vector3i;
@export var terrain_scale: Vector3;
@export var terrain_decorator_height: int;
@export var terrain_accessible_height: int;

## Get actual size of terrain area
func get_chunk_global_size() -> Vector3:
	return Vector3( terrain_size ) * terrain_scale;

func pick( state: ChunkGenState ) -> ChunkDefinition:
	return child.pick( state );

func get_decorator_set( state: ChunkGenState ) -> Array[ ChunkObjectData ]:
	
	var result: Array[ ChunkObjectData ]
	
	for object: ChunkObject in terrain_decorators.keys():
		for i in state.get_seeded_int() % ( terrain_decorators[ object ] + 1 ):
			
			var new_data: = ChunkObjectData.new();
			new_data.object = object;
			new_data.spawn_chance = 1.0;
			new_data.position.x = get_chunk_global_size().x * state.get_seeded_float();
			new_data.position.y = get_chunk_global_size().z * state.get_seeded_float();
			result.append( new_data );
	
	return result;

func _chunk_definition_added( leaf: ChunkDecTreeLeaf ) -> void:

	# Ensure that only definitions with matching Synchronized Properties are added to library
	if leaf.chunk:
		for property in SYNCHRONIZED_PROPERTIES:
			if leaf.chunk.get( property ) != get( property ):
				push_error( "Attempted to insert Chunk Definition with ", property, " of ", leaf.chunk.get( property ), " into Chunk Library with ", property, " of ", get( property ) );
				leaf.chunk = null;
