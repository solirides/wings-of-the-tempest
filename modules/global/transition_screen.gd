extends CanvasLayer

var scene = null
var scene_change_queued = false
var progress = []

signal fade_complete;
signal new_scene_loaded;

func _ready() -> void:
	self.visible = false
	$ColorRect.modulate = Color(1,1,1,0)

func _process(delta: float) -> void:
	if scene != null and scene_change_queued:
		if scene != "not a file":
			ResourceLoader.load_threaded_get_status(scene, progress)
		if progress[0] == 1:
			scene_change_queued = false
			#self.visible = true
			fade_complete.emit();
			await new_scene_loaded;
			fade_animation(false, 0.4)

func await_scene_change(scene:String):
	scene_change_queued = true
	self.scene = scene
	#self.visible = true
	fade_animation(true, 0.4)
	await fade_complete;
	get_tree().change_scene_to_packed.bind(ResourceLoader.load_threaded_get(scene)).call_deferred()
	await get_tree().scene_changed;
	new_scene_loaded.emit();

func await_scene_change_nofile( scene: PackedScene ) -> void:
	scene_change_queued = true
	self.scene = "not a file"
	#self.visible = true
	fade_animation(true, 0.4)
	await fade_complete;
	get_tree().change_scene_to_packed.bind( scene ).call_deferred()
	await get_tree().scene_changed;
	new_scene_loaded.emit();

var fade_tween:Tween
func fade_animation(state:bool, time:float):
	self.visible = true
	if fade_tween:
		fade_tween.kill()
	fade_tween = create_tween()
	$ColorRect.modulate = Color(1,1,1, !state)
	fade_tween.tween_property($ColorRect, "modulate", Color(1,1,1, state), time)
	if not state:
		fade_tween.tween_callback(fade_end)

func fade_end() -> void:
	self.visible = false
