extends ChunkTerrainSampler
class_name ChunkTerrainSamplerBar

@export var base_noise: Noise;
@export var wiggle_noise: Noise;

@export_group( "Bar", "bar" )
@export var bar_center: float;
@export var bar_deviation: float;
@export var bar_dropoff: float = 1;



func get_deviation_on_minor_axis( voxel: Vector3 ) -> float:
	return bar_deviation * wiggle_noise.get_noise_1d( voxel[ get_major_axis() ] );

func set_seed( new_seed: int ) -> void:
	base_noise.seed = new_seed;
	wiggle_noise.seed = rand_from_seed( base_noise.seed )[0];

func sample( voxel: Vector3i, max_height: float ) -> float:
	
	var slope: float = -pow( ( voxel[ get_minor_axis() ] - bar_center ) * bar_dropoff - get_deviation_on_minor_axis( voxel ), 2 );
	slope = max( -4, slope );
	
	return ( base_noise.get_noise_2d( voxel.x, voxel.z ) * 0.5 + 0.5 ) \
		* max_height - voxel.y + slope;
