class_name LevelDef
extends Resource
## Un mapa como DATOS: solo el trazado (donde esta cada cosa), nunca el aspecto. Un mapa es un
## archivo `data/maps/<tema>/<nombre>.tres` con este recurso; LevelBuilder construye el nivel por
## codigo a partir de el y LevelCatalog los encuentra todos solos (no hay lista que tocar).
## Como se ve (colores, fondo, dibujo de las plataformas) sale del tema: LevelTheme y LevelSkin.
## La guia para hacer mapas esta en docs/MAPAS.md.
##
## Medidas en px del mundo; x crece a la derecha e y hacia ABAJO. Un rectangulo es
## Rect2(x, y, ancho, alto) con (x, y) en su esquina de arriba a la izquierda: la `y` de una
## plataforma es la altura a la que se pisa.

## Lo que sube la cadera sobre el suelo al aparecer (px): un punto de `spawns` es donde se apoyan
## los pies y el jugador aparece con la cadera esta distancia por encima (cae un poco y queda de pie).
const SPAWN_HIP_HEIGHT: float = 80.0
const SPAWN_COUNT: int = 4
## Margen de la zona de muerte automatica alrededor de la geometria: lados, arriba y abajo (px).
const AUTO_BLAST_SIDE: float = 600.0
const AUTO_BLAST_TOP: float = 700.0
const AUTO_BLAST_BOTTOM: float = 600.0
const KEY_KIND: String = "kind"
const KEY_RECT: String = "rect"
const KEY_WEAPON: String = "weapon"
const KEY_AT: String = "at"
## Tipos de pieza: la palabra que se escribe en `pieces` y su HazardAnchor.Kind.
const PIECE_KINDS: Dictionary[String, int] = {
	"spikes": HazardAnchor.Kind.SPIKES,
	"lava": HazardAnchor.Kind.LAVA,
	"laser": HazardAnchor.Kind.LASER,
	"saw": HazardAnchor.Kind.SAW,
	"crates": HazardAnchor.Kind.CRATES,
	"platform": HazardAnchor.Kind.PLATFORM,
	"conveyor": HazardAnchor.Kind.CONVEYOR,
	"ghost": HazardAnchor.Kind.GHOST,
	"crusher": HazardAnchor.Kind.CRUSHER,
	"pillar": HazardAnchor.Kind.PILLAR,
	"sweep_laser": HazardAnchor.Kind.SWEEP_LASER,
	"pendulum": HazardAnchor.Kind.PENDULUM,
	"boxes": HazardAnchor.Kind.BOXES,
	"barrel": HazardAnchor.Kind.BARREL,
	"ice": HazardAnchor.Kind.ICE,
	"chain": HazardAnchor.Kind.CHAIN,
	"chain_platform": HazardAnchor.Kind.CHAIN_PLATFORM,
	"boss_doorkeeper": HazardAnchor.Kind.BOSS_DOORKEEPER,
	"boss_armour": HazardAnchor.Kind.BOSS_ARMOUR,
	"boss_jester": HazardAnchor.Kind.BOSS_JESTER,
	"boss_throne": HazardAnchor.Kind.BOSS_THRONE,
}

## Numero del mapa. Viaja por la red: no se cambia ni se reutiliza nunca, y cae en el rango de su
## tema (LevelTheme.FIRST_ID..LAST_ID).
@export var id: int = -1
## Clave del tema (LevelTheme.KEYS): &"woods", &"halloween"... Es tambien el nombre de su carpeta.
@export var theme: StringName = &""
## Nombre que ve el jugador, en espanol y unico en todo el catalogo.
@export var display_name: String = ""
## Bloques solidos: no se atraviesan por ningun lado. Minimo 48 px de grosor.
@export var solids: Array[Rect2] = []
## Plataformas atravesables: se sube saltando a traves y se baja con abajo + salto.
@export var platforms: Array[Rect2] = []
## Los 4 puntos de aparicion: donde se apoyan los pies (x, y de la parte de arriba de una pieza
## fija). El jugador aparece SPAWN_HIP_HEIGHT px por encima.
@export var spawns: PackedVector2Array = PackedVector2Array()
## Zona de muerte: quien sale de este rectangulo pierde una vida. Sin area (lo normal) se calcula
## sola alrededor de la geometria fija (get_blast_rect).
@export var blast_rect: Rect2 = Rect2()
## Trampas y mecanicas: cada una es un diccionario con "kind" (una clave de PIECE_KINDS), "rect"
## (Rect2: lo que ocupa) y, si se quiere, parametros del tipo con el nombre de los campos de su
## recurso de datos (MechBlink para "ghost", MechPath para "platform"...). Ver docs/MAPAS.md.
@export var pieces: Array[Dictionary] = []
## Armas fijas del mapa: {"weapon": clave, "at": Vector2}. RESERVADO: se guarda y se valida su
## forma, pero aun no hace nada (las armas no estan integradas en esta base).
@export var weapons: Array[Dictionary] = []


## Recurso de parametros (con sus valores por defecto) del tipo de pieza `kind`, o null si ese tipo
## no tiene parametros.
static func make_params(kind: int) -> Resource:
	match kind:
		HazardAnchor.Kind.PLATFORM:
			return MechPath.new()
		HazardAnchor.Kind.CONVEYOR:
			return MechBelt.new()
		HazardAnchor.Kind.GHOST:
			return MechBlink.new()
		HazardAnchor.Kind.CRUSHER:
			return MechCrush.new()
		HazardAnchor.Kind.PILLAR:
			return MechSink.new()
		HazardAnchor.Kind.SWEEP_LASER:
			return MechSweep.new()
		HazardAnchor.Kind.PENDULUM:
			return MechSwing.new()
		HazardAnchor.Kind.BOXES:
			return MechStack.new()
		HazardAnchor.Kind.BARREL:
			return MechKeg.new()
		HazardAnchor.Kind.ICE:
			return MechFrost.new()
		HazardAnchor.Kind.CHAIN, HazardAnchor.Kind.CHAIN_PLATFORM:
			return MechLink.new()
		HazardAnchor.Kind.BOSS_DOORKEEPER, HazardAnchor.Kind.BOSS_ARMOUR:
			return MechGuardian.new()
		HazardAnchor.Kind.BOSS_JESTER, HazardAnchor.Kind.BOSS_THRONE:
			return MechGuardian.new()
	return null


## Palabra con la que se escribe ese tipo de pieza, o "" si no es de los que se pueden poner.
static func get_kind_key(kind: int) -> String:
	for key: String in PIECE_KINDS:
		if PIECE_KINDS[key] == kind:
			return key
	return ""


## Tema del mapa (LevelTheme.Id), o LevelTheme.NONE si su clave no existe.
func get_theme_id() -> int:
	return LevelTheme.find(theme)


## Rectangulo que envuelve la geometria fija (solidos y plataformas); sin area si no hay ninguna.
func get_bounds() -> Rect2:
	var all: Array[Rect2] = []
	all.append_array(solids)
	all.append_array(platforms)
	if all.is_empty():
		return Rect2()
	var bounds: Rect2 = all[0]
	for rect: Rect2 in all:
		bounds = bounds.merge(rect)
	return bounds


## Zona de muerte del mapa: la escrita o, si no tiene area, la geometria fija mas los margenes
## AUTO_BLAST_*.
func get_blast_rect() -> Rect2:
	if blast_rect.has_area():
		return blast_rect
	return get_bounds().grow_individual(
		AUTO_BLAST_SIDE,
		AUTO_BLAST_TOP,
		AUTO_BLAST_SIDE,
		AUTO_BLAST_BOTTOM,
	)


## Tipo (HazardAnchor.Kind) de la pieza `index`, o NONE si no se entiende.
func get_piece_kind(index: int) -> int:
	var raw: Variant = pieces[index].get(KEY_KIND)
	if raw is String:
		var key: String = raw
		if PIECE_KINDS.has(key):
			return PIECE_KINDS[key]
	return HazardAnchor.Kind.NONE


## Rectangulo de la pieza `index`; sin area si falta o no es un Rect2.
func get_piece_rect(index: int) -> Rect2:
	var raw: Variant = pieces[index].get(KEY_RECT)
	if raw is Rect2:
		var rect: Rect2 = raw
		return rect
	return Rect2()


## Parametros de la pieza `index` ya rellenos (null si su tipo no lleva). Lo que no se entienda se
## ignora aqui y lo cuenta validate().
func make_piece_params(index: int) -> Resource:
	var params: Resource = make_params(get_piece_kind(index))
	if params == null:
		return null
	var entry: Dictionary = pieces[index]
	for raw_key: Variant in entry:
		if not (raw_key is String):
			continue
		var key: String = raw_key
		if key == KEY_KIND or key == KEY_RECT or not _has_field(params, key):
			continue
		var value: Variant = entry[raw_key]
		if _fits(value, params.get(key)):
			params.set(key, value)
	return params


## Problemas de FORMATO del mapa (lo que se puede decir sin construirlo); vacio si esta bien
## escrito. Las reglas de diseno las comprueban Level.validate() y LevelAudit sobre el nivel hecho.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var theme_id: int = get_theme_id()
	if theme_id == LevelTheme.NONE:
		problems.append("el tema '%s' no existe" % theme)
	elif theme_id == LevelTheme.Id.CLASSIC:
		problems.append("el tema clasico es de los niveles hechos a mano: no admite mapas de datos")
	elif LevelTheme.get_of_level(id) != theme_id:
		problems.append(
			"el id %d no esta en el rango del tema '%s' (%d-%d)"
			% [id, theme, LevelTheme.FIRST_ID[theme_id], LevelTheme.LAST_ID[theme_id]]
		)
	if display_name.strip_edges().is_empty():
		problems.append("no tiene nombre")
	if solids.is_empty() and platforms.is_empty():
		problems.append("no tiene geometria")
	for index: int in solids.size():
		if not _is_good_rect(solids[index]):
			problems.append("el solido %d no tiene un rectangulo valido" % index)
	for index: int in platforms.size():
		if not _is_good_rect(platforms[index]):
			problems.append("la plataforma %d no tiene un rectangulo valido" % index)
	if spawns.size() != SPAWN_COUNT:
		problems.append("tiene %d puntos de aparicion; deben ser %d" % [spawns.size(), SPAWN_COUNT])
	if blast_rect != Rect2() and not _is_good_rect(blast_rect):
		problems.append("la zona de muerte no es un rectangulo valido")
	for index: int in pieces.size():
		for problem: String in _validate_piece(index):
			problems.append("pieza %d: %s" % [index, problem])
	for index: int in weapons.size():
		var entry: Dictionary = weapons[index]
		var weapon: Variant = entry.get(KEY_WEAPON)
		if not (weapon is String) or str(weapon).is_empty() or not (entry.get(KEY_AT) is Vector2):
			problems.append("arma %d: hacen falta \"weapon\" (texto) y \"at\" (Vector2)" % index)
	return problems


func _validate_piece(index: int) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var entry: Dictionary = pieces[index]
	var kind: int = get_piece_kind(index)
	if kind == HazardAnchor.Kind.NONE:
		problems.append(
			"\"kind\" debe ser uno de: %s" % ", ".join(PackedStringArray(PIECE_KINDS.keys()))
		)
		return problems
	if not _is_good_rect(get_piece_rect(index)):
		problems.append("\"rect\" debe ser un Rect2 con ancho y alto positivos")
	var params: Resource = make_params(kind)
	for raw_key: Variant in entry:
		if not (raw_key is String):
			problems.append("una clave no es texto")
			continue
		var key: String = raw_key
		if key == KEY_KIND or key == KEY_RECT:
			continue
		if params == null or not _has_field(params, key):
			problems.append("el tipo \"%s\" no tiene el parametro \"%s\"" % [entry[KEY_KIND], key])
		elif not _fits(entry[raw_key], params.get(key)):
			problems.append("el parametro \"%s\" no es del tipo que toca" % key)
	var filled: Resource = make_piece_params(index)
	if filled != null and filled.has_method(&"validate"):
		var found: Variant = filled.call(&"validate")
		if found is PackedStringArray:
			var found_list: PackedStringArray = found
			problems.append_array(found_list)
	return problems


static func _is_good_rect(rect: Rect2) -> bool:
	return rect.position.is_finite() and rect.size.is_finite() and rect.size.x > 0.0 \
			and rect.size.y > 0.0


## Verdadero si `params` tiene un campo de datos (variable exportada del script) con ese nombre.
static func _has_field(params: Resource, key: String) -> bool:
	for property: Dictionary in params.get_property_list():
		var usage: int = property["usage"]
		if property["name"] == key and (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			return (usage & PROPERTY_USAGE_STORAGE) != 0
	return false


## Verdadero si `value` vale para un campo que hoy tiene `current`: el mismo tipo, o un entero
## donde va un decimal.
static func _fits(value: Variant, current: Variant) -> bool:
	if typeof(value) == typeof(current):
		return true
	return typeof(value) == TYPE_INT and typeof(current) == TYPE_FLOAT
