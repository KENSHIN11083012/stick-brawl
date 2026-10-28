class_name LevelTheme
extends RefCounted
## Temas de los mapas: a que familia pertenece cada mapa y COMO SE VE. Es la unica tabla que hay
## que tocar para cambiar el aspecto de todos los mapas de un tema: los mapas (data/maps/) solo
## dicen donde esta cada cosa, nunca de que color es ni como se dibuja.
##
## De un tema salen:
##   - su clave (`KEYS`, lo que escribe un mapa en `theme` y el nombre de su carpeta) y su nombre;
##   - el rango de ids de sus mapas (`FIRST_ID`..`LAST_ID`). Los ids viajan por la red en un byte:
##     no se cambian ni se reutilizan, y un tema nunca invade el rango de otro;
##   - cuantos mapas se quieren hacer de ese tema (`TARGET_MAPS`, solo informativo);
##   - el matiz del fondo (centro y borde de la vineta de BackdropDesign) y, derivados de el, los
##     colores de las plataformas;
##   - como se pinta la geometria (`make_skin`): WoodSkin en el Bosque (sub-fase 10a), MetalSkin en
##     la Fabrica (10b); el LevelSkin plano en el resto.
##
## Arte definitivo de otro tema: una clase que herede de LevelSkin (texturas, bordes, adornos)
## devuelta desde make_skin, y su paisaje en ThemeScenery (como WoodsBackdrop). Ningun mapa cambia.
##
## Rangos de ids (0-254; 255 es "ninguno" en los mensajes):
##   0-9 clasico (los niveles hechos a mano: 0 el de prueba, 1-5 los de juego; 6-9 sin usar)
##   10-199 los temas de abajo; 170-199 libres para temas futuros
##   200-254 niveles de prueba que no salen en ningun sitio (LevelLoader.TEST_LEVELS)

enum Id {
	CLASSIC,
	WOODS,
	DESERT,
	FACTORY,
	CASTLE,
	WINTER,
	LASER,
	WESTERN,
	LAVA,
	HALLOWEEN,
	BOSS,
}

const COUNT: int = 11
const NONE: int = -1
const KEYS: Array[StringName] = [
	&"classic",
	&"woods",
	&"desert",
	&"factory",
	&"castle",
	&"winter",
	&"laser",
	&"western",
	&"lava",
	&"halloween",
	&"boss",
]
const NAMES: Array[String] = [
	"Clasico",
	"Bosque",
	"Desierto",
	"Fabrica",
	"Castillo",
	"Invierno",
	"Laser",
	"Oeste",
	"Lava",
	"Halloween",
	"Jefes",
]
## Primer y ultimo id de cada tema. No se cambian: los ids viajan por la red.
const FIRST_ID: Array[int] = [0, 10, 20, 35, 55, 80, 100, 115, 130, 145, 160]
const LAST_ID: Array[int] = [9, 19, 34, 54, 79, 99, 114, 129, 144, 159, 169]
## Mapas que se quieren de cada tema (los del original; el clasico son los 5 de siempre).
const TARGET_MAPS: Array[int] = [5, 4, 10, 12, 18, 13, 8, 10, 10, 7, 4]
## Matiz del fondo: color del centro de la vineta y color de los bordes. Oscuros a proposito: la
## luminancia del centro no pasa de BackdropDesign.MAX_LUMINANCE (lo comprueba test_level_def).
## El del clasico no se usa: sus niveles siguen con los seis matices de BackdropDesign.
const CENTER: Array[Color] = [
	Color(0.180, 0.196, 0.227),
	Color(0.150, 0.215, 0.185),
	Color(0.235, 0.205, 0.160),
	Color(0.195, 0.195, 0.205),
	Color(0.190, 0.185, 0.235),
	Color(0.165, 0.215, 0.255),
	Color(0.215, 0.165, 0.235),
	Color(0.240, 0.195, 0.165),
	Color(0.245, 0.170, 0.160),
	Color(0.205, 0.170, 0.245),
	Color(0.210, 0.160, 0.190),
]
const EDGE: Array[Color] = [
	Color(0.000, 0.020, 0.100),
	Color(0.000, 0.055, 0.045),
	Color(0.075, 0.045, 0.010),
	Color(0.020, 0.020, 0.030),
	Color(0.030, 0.015, 0.090),
	Color(0.000, 0.045, 0.120),
	Color(0.060, 0.000, 0.100),
	Color(0.085, 0.035, 0.015),
	Color(0.100, 0.015, 0.010),
	Color(0.050, 0.010, 0.120),
	Color(0.060, 0.000, 0.050),
]


static func is_valid(theme: int) -> bool:
	return theme >= 0 and theme < COUNT


## Tema con esa clave (&"woods"...), o NONE.
static func find(key: StringName) -> int:
	return KEYS.find(key)


static func get_key(theme: int) -> StringName:
	return KEYS[theme] if is_valid(theme) else &""


## Nombre del tema para ensenar al jugador.
static func get_display_name(theme: int) -> String:
	return NAMES[theme] if is_valid(theme) else ""


## Tema al que pertenece ese id de nivel por su rango, o NONE (ids libres y niveles de prueba).
static func get_of_level(level_id: int) -> int:
	for theme: int in COUNT:
		if level_id >= FIRST_ID[theme] and level_id <= LAST_ID[theme]:
			return theme
	return NONE


## Cuantos ids tiene reservados el tema.
static func get_capacity(theme: int) -> int:
	return LAST_ID[theme] - FIRST_ID[theme] + 1 if is_valid(theme) else 0


static func get_center_color(theme: int) -> Color:
	return CENTER[theme] if is_valid(theme) else CENTER[Id.CLASSIC]


static func get_edge_color(theme: int) -> Color:
	return EDGE[theme] if is_valid(theme) else EDGE[Id.CLASSIC]


## Como se pinta la geometria de los mapas de ese tema: cada tema con arte definitivo, con su aspecto
## (WoodSkin, MetalSkin, StoneSkin...); los demas, con el dibujo plano de LevelSkin.
static func make_skin(theme: int) -> LevelSkin:
	match theme:
		Id.WOODS:
			return WoodSkin.new()
		Id.FACTORY:
			return MetalSkin.new()
		Id.CASTLE:
			return StoneSkin.new()
		Id.LASER:
			return LabSkin.new()
		Id.LAVA:
			return BasaltSkin.new()
		Id.HALLOWEEN:
			return GraveSkin.new()
		Id.BOSS:
			return ThroneSkin.new()
	return LevelSkin.new()
