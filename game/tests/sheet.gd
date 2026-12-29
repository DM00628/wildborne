extends SceneTree
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var n := a.size() - 1
	var out := Image.create(1920, 540 * int(ceil(n / 2.0)), false, Image.FORMAT_RGB8)
	for i in n:
		var im := Image.load_from_file(a[i + 1]); im.resize(960, 540, Image.INTERPOLATE_LANCZOS); im.convert(Image.FORMAT_RGB8)
		out.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i((i % 2) * 960, int(i / 2.0) * 540))
	out.save_png(a[0]); quit()
