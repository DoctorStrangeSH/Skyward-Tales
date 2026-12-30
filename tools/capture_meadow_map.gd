extends SceneTree

## Capture static scenery, including the shader-defined cove and the cart path.
## Run with a graphical Godot instance and --script res://tools/capture_meadow_map.gd.
func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var world := preload("res://scripts/world.gd").new()
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1920, 1280)
	root.add_child(world)
	var camera := Camera2D.new()
	camera.position = world.map_size() * 0.5
	camera.zoom = Vector2(root.size) / world.map_size()
	root.add_child(camera)
	camera.make_current()
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.get_size() != root.size:
		push_error("A windowed 1920×1280 renderer is required for the island map.")
		quit(1)
		return
	image.resize(640, 426, Image.INTERPOLATE_LANCZOS)
	var error := image.save_png("res://assets/world/greenreach_mini.png")
	quit(0 if error == OK else 1)
