extends Label3D

func _ready() -> void:
	text = text.replace( "\\n", "\n" );
