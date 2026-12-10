extends Sprite3D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	var prob = 0.03
	if Global.hat_mania:
		prob = 2.0
	
	self.visible = false
	randomize()
	if randf() < prob:
		if Global.hat_score >= 3 && Global.hat_mania == false:
			return
		self.visible = true
		Global.hat_score += 1
