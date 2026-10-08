class_name MenuBlur
extends ColorRect
## Fondo de un menu que se abre encima del juego (el de la partida y sus opciones): lo que hay
## detras, oscurecido hacia el azul marino y desenfocado. Solo se pinta mientras se ve; no toca la
## fisica ni el juego, que sigue corriendo debajo. No recibe el raton.
##
## El desenfoque lee la pantalla ya dibujada (hint_screen_texture) en un nivel de mipmap bajo: el
## motor copia la pantalla una vez por frame y la reduce con un filtro gaussiano, asi que cuesta
## poco y no depende del tamano del desenfoque. Lee el color antes del glow (la interfaz se dibuja
## antes), en lineal con HDR 2D, y lo devuelve igual: vale con el glow encendido o apagado.
## Con `blur_enabled` apagado queda solo el oscurecido (un rectangulo translucido).
##
## `color` es el tinte: su alpha dice cuanto tapa (0 = se ve el juego tal cual, 1 = liso).

const TINT: Color = Color(0.0, 0.012, 0.06, 0.86)
## Nivel de mipmap que se lee: cada nivel dobla el radio del desenfoque.
const BLUR_LOD: float = 2.6
const SHADER_CODE: String = """shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float lod = 2.6;

void fragment() {
	vec3 behind = textureLod(screen_texture, SCREEN_UV, lod).rgb;
	COLOR = vec4(mix(behind, COLOR.rgb, COLOR.a), 1.0);
}
"""

static var _shader: Shader = null

var blur_enabled: bool = true:
	set = set_blur_enabled


func _init() -> void:
	name = "Blur"
	color = TINT
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_blur_enabled(true)


func set_blur_enabled(value: bool) -> void:
	blur_enabled = value
	if not value:
		material = null
		return
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = get_shader()
	shader_material.set_shader_parameter(&"lod", BLUR_LOD)
	material = shader_material


## El shader del desenfoque (uno para todos).
static func get_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	return _shader


## Lo que queda de un color del juego visto a traves de este fondo (sin contar el desenfoque).
static func dim(behind: Color) -> Color:
	return UiTheme.over(TINT, behind)
