extends SceneTree
## Rasterises icon.svg to the PNG sizes the web manifest needs.
func _initialize() -> void:
	var svg := FileAccess.get_file_as_string("res://icons/icon.svg")
	for s in [180, 192, 512]:
		var i := Image.new(); i.load_svg_from_string(svg, s / 512.0)
		i.save_png("res://icons/icon_%d.png" % s)
	quit()
