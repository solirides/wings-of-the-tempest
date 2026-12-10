extends Resource
class_name ChunkObject

enum HeightMode {
	FIXED,
	SNAP,
	ACCESSIBLE,
}

@export var name: String;
@export var scene: PackedScene;
@export var height_mode: HeightMode;
@export var height_offset: float;
@export var fail_height: float;
@export var random_rotate: bool = false;
@export var allow_mirroring: bool = true;
@export var property_overrides: Dictionary[ String, Variant ];
