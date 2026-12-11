extends Control


func _ready() -> void:
	change_hydration_vignette_alpha(0)

func enable_vignette(state: bool):
	$Vignette.visible = state

func change_vignette_color(color: Color):
	$Vignette.material.set_shader_parameter("color", color)

func change_hydration_vignette_alpha(alpha: float):
	$Vignette2.material.set_shader_parameter("alpha", alpha)
