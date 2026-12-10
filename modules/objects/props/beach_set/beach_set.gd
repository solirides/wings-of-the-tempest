extends Node3D

func _ready() -> void:
	%TowelRotor.rotate_y( randf() * 2 * PI );
	%TowelDecal.rotate_y( randf() * 2 * PI );
	%TowelDecal.size.x *= randf_range( 0.8, 1.2 );
	%TowelDecal.size.z *= randf_range( 0.8, 1.2 );
	%TowelDecal.modulate.h = randf();
