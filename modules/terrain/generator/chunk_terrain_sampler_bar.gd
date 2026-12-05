extends ChunkTerrainSampler
class_name ChunkTerrainSamplerBar

@export var base_noise: Noise;
@export var wiggle_noise: Noise;

@export_group( "Bar", "bar" )
@export_enum( "X:0", "Z:2" ) var bar_axis: int;
@export var bar_deviation: float;
@export var bar_dropoff: float = 1;



func set_seed( new_seed: int ) -> void:
	base_noise.seed = new_seed;
	wiggle_noise.seed = rand_from_seed( base_noise.seed )[0];

func sample( voxel: Vector3i, max_height: float ) -> float:
	return ( base_noise.get_noise_2d( voxel.x, voxel.z ) * 0.5 + 0.5 ) \
		* max_height - voxel.y \
		- pow( ( voxel[ 2 - bar_axis ] ) * bar_dropoff + bar_deviation * wiggle_noise.get_noise_1d( voxel[ bar_axis ] ), 2 );
