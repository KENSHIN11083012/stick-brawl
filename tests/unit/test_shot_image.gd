extends GutTest
## ShotImage: de color lineal en flotante a sRGB de 8 bits sin perder los tonos oscuros.


func test_encode_matches_the_srgb_curve() -> void:
	assert_eq(ShotImage.encode(0.0), 0)
	assert_eq(ShotImage.encode(1.0), 255)
	assert_eq(ShotImage.encode(0.5), 188)
	assert_eq(ShotImage.encode(0.2140), 127, "el gris medio")
	assert_eq(ShotImage.encode(0.001), 3, "el tramo recto de abajo")
	assert_eq(ShotImage.encode(3.0), 255, "lo que pasa de 1.0 se recorta")
	assert_eq(ShotImage.encode(-0.5), 0)
	assert_eq(ShotImage.encode(NAN), 0)
	assert_eq(ShotImage.encode(INF), 255)


func test_dark_gradient_keeps_its_steps() -> void:
	# 64 tonos oscuros en lineal, de 0 a sRGB 60 mas o menos.
	var width: int = 64
	var linear: Image = Image.create(width, 1, false, Image.FORMAT_RGBAH)
	for x: int in width:
		var value: float = Color(x / 255.0, x / 255.0, x / 255.0).srgb_to_linear().r
		linear.set_pixel(x, 0, Color(value, value * 0.5, 0.0, 1.0))
	var converted: Image = ShotImage.to_srgb8(linear)
	assert_eq(converted.get_format(), Image.FORMAT_RGB8)
	assert_eq(converted.get_size(), Vector2i(width, 1))
	var levels: Dictionary[int, bool] = { }
	var worst: int = 0
	for x: int in width:
		var red: int = converted.get_pixel(x, 0).r8
		levels[red] = true
		worst = maxi(worst, absi(red - x))
	assert_lte(worst, 1, "cada tono vuelve a su valor sRGB")
	assert_gte(levels.size(), 60, "no se juntan en unos pocos escalones")
	# El camino corto (pasar antes a 8 bits) deja esos 64 tonos en 13: por eso existe esto.
	var short_way: Image = linear.duplicate() as Image
	short_way.convert(Image.FORMAT_RGBA8)
	short_way.linear_to_srgb()
	var coarse: Dictionary[int, bool] = { }
	for x: int in width:
		coarse[short_way.get_pixel(x, 0).r8] = true
	assert_lte(coarse.size(), 16, "pasando antes a 8 bits quedan muchos menos tonos")
	gut.p(
		"tonos distintos: %d con la tabla, %d pasando antes a 8 bits"
		% [levels.size(), coarse.size()]
	)


func test_bright_and_hdr_colors_are_clipped_not_wrapped() -> void:
	var linear: Image = Image.create(3, 1, false, Image.FORMAT_RGBAF)
	linear.set_pixel(0, 0, Color(1.0, 0.0, 0.2140, 1.0))
	linear.set_pixel(1, 0, Color(4.0, 1.5, 0.5, 1.0))
	linear.set_pixel(2, 0, Color(0.0, 0.0, 0.0, 0.0))
	var converted: Image = ShotImage.to_srgb8(linear)
	assert_eq(linear.get_format(), Image.FORMAT_RGBAF, "la imagen de origen no se toca")
	assert_eq(converted.get_pixel(0, 0).r8, 255)
	assert_eq(converted.get_pixel(0, 0).g8, 0)
	assert_eq(converted.get_pixel(0, 0).b8, 127)
	assert_eq(converted.get_pixel(1, 0).r8, 255)
	assert_eq(converted.get_pixel(1, 0).g8, 255)
	assert_eq(converted.get_pixel(1, 0).b8, 188)
	assert_eq(converted.get_pixel(2, 0).r8, 0)
