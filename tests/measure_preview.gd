extends SceneTree
## Renders every meteor of the codex alone at zoom 1 (BOOST off) and prints the size of what is drawn, to set the zoom table of meteor_preview.gd.
const MeteorPreview = preload("res://scripts/ui/meteor_preview.gd")
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	var catalog: Dictionary = root.get_node("App").source_catalog
	var host := Control.new()
	root.add_child(host)
	var out := {}
	for meteor: Dictionary in catalog.meteors:
		var id := int(meteor.id)
		if id in [3, 11]: continue
		var picture: Control = MeteorPreview.new()
		picture.use_boost = true
		host.add_child(picture)
		picture.show_kind(id, catalog)
		for i in 8: await process_frame
		await RenderingServer.frame_post_draw
		var image: Image = picture.viewport.get_texture().get_image()
		image.resize(210, 210)
		var low := Vector2(1e9, 1e9)
		var high := Vector2(-1e9, -1e9)
		var count := 0
		for y in 210:
			for x in 210:
				var colour := image.get_pixel(x, y)
				if colour.get_luminance() > 0.22:
					low = low.min(Vector2(x, y)); high = high.max(Vector2(x, y)); count += 1
		var extent := high - low
		out[id] = [snappedf(extent.x, 1.0), snappedf(extent.y, 1.0), count]
		print("KIND ", id, " ", meteor.name, " extent ", extent, " pixels ", count)
		picture.queue_free()
		await process_frame
	quit()
