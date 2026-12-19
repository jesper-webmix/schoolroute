extends Node
func _ready() -> void:
	var game := OS.get_cmdline_user_args().has("game")
	if game:
		get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
	for i in 25:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/%s.png" % ("game" if game else "menu"))
	get_tree().quit()
