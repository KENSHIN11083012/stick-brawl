class_name ShotImage
extends RefCounted
## Conversion de una captura del viewport a una imagen que se pueda guardar y mirar.
##
## Con HDR 2D el viewport guarda color lineal en medio flotante, y un PNG necesita sRGB de 8 bits.
## Image.linear_to_srgb() solo acepta imagenes de 8 bits, asi que el camino corto es pasar primero a
## 8 bits y convertir despues; pero en lineal los tonos oscuros caben en muy pocos valores (los 64
## mas oscuros de sRGB se quedan en 13), y un fondo oscuro en degradado sale a franjas que en
## pantalla no existen. to_srgb8() convierte canal a canal desde el medio flotante, con una
## tabla, y no pierde nada. Tarda del orden de un segundo para 1280x720: es para capturas, no para
## cada frame.


## Copia en sRGB de 8 bits (RGB8) de una imagen en color lineal, del formato que sea. Lo que pasa
## de 1.0 se recorta, como en pantalla; lo negativo o no finito queda en 0.
static func to_srgb8(linear: Image) -> Image:
	var source: Image = linear.duplicate() as Image
	source.convert(Image.FORMAT_RGBAH)
	var halves: PackedByteArray = source.get_data()
	var table: PackedByteArray = make_table()
	var pixels: int = source.get_width() * source.get_height()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(pixels * 3)
	for pixel: int in pixels:
		var from: int = pixel * 8
		var to: int = pixel * 3
		bytes[to] = table[halves.decode_u16(from)]
		bytes[to + 1] = table[halves.decode_u16(from + 2)]
		bytes[to + 2] = table[halves.decode_u16(from + 4)]
	return Image.create_from_data(
		source.get_width(),
		source.get_height(),
		false,
		Image.FORMAT_RGB8,
		bytes,
	)


## Valor sRGB (0-255) de un valor lineal.
static func encode(value: float) -> int:
	if is_nan(value):
		return 0
	var clean: float = clampf(value, 0.0, 1.0)
	var encoded: float = clean * 12.92
	if clean > 0.0031308:
		encoded = 1.055 * pow(clean, 1.0 / 2.4) - 0.055
	return clampi(roundi(encoded * 255.0), 0, 255)


## Tabla con el valor sRGB de cada uno de los 65536 medios flotantes posibles.
static func make_table() -> PackedByteArray:
	var table: PackedByteArray = PackedByteArray()
	table.resize(65536)
	var probe: PackedByteArray = PackedByteArray([0, 0])
	for bits: int in 65536:
		probe.encode_u16(0, bits)
		table[bits] = encode(probe.decode_half(0))
	return table
