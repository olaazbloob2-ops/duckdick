extends RefCounted

static func panel_texture(base: Color, seam: Color, size: int = 256) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.08
	for y in size:
		for x in size:
			var n := noise.get_noise_2d(x, y) * 0.06
			var c := Color(base.r + n, base.g + n, base.b + n)
			if x % 64 == 0 or y % 32 == 0:
				c = c.lerp(seam, 0.55)
			elif x % 64 == 1 or y % 32 == 1:
				c = c.lerp(seam, 0.2)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)
