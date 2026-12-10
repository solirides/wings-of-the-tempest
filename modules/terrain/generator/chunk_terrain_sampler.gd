@abstract
extends Resource
class_name ChunkTerrainSampler

@export_enum( "X:0", "Z:2" ) var major_axis: int;

func get_major_axis() -> int:
	return major_axis;

func get_minor_axis() -> int:
	return 2 - major_axis;

@warning_ignore("unused_parameter")
func get_deviation_on_minor_axis( voxel: Vector3 ) -> float:
	return 0.0;

@warning_ignore("unused_parameter")
func set_seed( new_seed: int ) -> void:
	pass;

@warning_ignore("unused_parameter")
func sample( voxel: Vector3i, max_height: float ) -> float:
	return 0.0;
