# Investigacion: Arte, audio, licencias y aspectos legales

> Material de apoyo generado el 2026-10-07 por agentes de investigacion. **Si contradice `docs/PLAN.md`, manda `docs/PLAN.md`.**
> Nada de esto se ejecuto en Godot: los datos marcados como no verificados se comprueban en la sub-fase que los usa.

## Resumen

Conclusion central: para un juego de stickmen minimalista, el 80% del arte NO debe venir de IA ni de packs: se dibuja en Godot (Line2D/_draw para stickmen, GPUParticles2D para sangre/chispas, glow via HDR 2D + WorldEnvironment modo Canvas, shaders canvas_item para flash/outline/dissolve, Parallax2D para fondos). La IA solo aporta de verdad en: fondos por capas, key art/capsulas de tienda, trailer, y opcionalmente armas/iconos en SVG.
Higgsfield: SI existe MCP OFICIAL alojado en https://mcp.higgsfield.ai/mcp (OAuth, sin API key) y un CLI oficial MIT (@higgsfield/cli). Agrega 30-40+ modelos de imagen y video (Nano Banana Pro, GPT Image 2, FLUX.2, Soul V2, Seedream, Kling, Veo, Seedance) y el CLI lista ademas 3D y audio. Tiene quitar-fondo con alfa, pero no generacion nativa con transparencia confirmada. Sirve para fondos y marketing; NO sirve para tiles exactos, hojas de sprites consistentes ni animacion de stickmen. Precios y requisito de plan de pago para el MCP solo los pude confirmar en fuentes de terceros (contradictorias entre si): tratar como dato a verificar.
Para armas e iconos con fondo transparente lo mas adecuado es Recraft (SVG nativo, MCP oficial remoto https://mcp.recraft.ai/mcp; plan gratis NO da derechos comerciales) o SVG escrito a mano por el agente. PixelLab/Retro Diffusion solo si se elige pixel art. 3D con IA (Meshy/Tripo/Hunyuan3D/TRELLIS.2) es sobreingenieria aqui; ademas los modelos locales piden 24-29 GB de VRAM y la RTX 4050 de portatil no llega.
Audio: jsfxr (Unlicense, paquete npm con CLI sfxr-to-wav, ejecutable por el agente con Node 24) + Kenney audio CC0 + Sonniss GDC cubren los SFX gratis. ElevenLabs SFX exige plan de pago (desde 6 USD/mes) para uso comercial. Musica: incompetech (CC BY 4.0) u OpenGameArt; Suno solo con plan de pago y con limite de descargas permitidas (ToS vigente desde 2026-09-03); Udio desactivo descargas tras su acuerdo con UMG, no es viable. Godot: WAV para SFX cortos, Ogg Vorbis para musica.
Ajustes Godot confirmados en docs 4.7: base 1920x1080, stretch mode canvas_items, aspect expand; compresion Lossless para 2D, evitar VRAM Compressed; mipmaps solo si la camara aleja.
Legal: las mecanicas (dano en %, knockback, stocks, ragdoll, armas que caen) no tienen copyright; si lo tienen nombre, logo, arte, sonidos, niveles concretos y el look-and-feel (Tetris v. Xio). Usar nombre propio sin "Stick Fight" ni "Smash". Steam obliga a declarar arte/sonido/musica generados por IA en el Content Survey (el uso de IA para escribir codigo no es el foco). Godot MIT exige incluir el texto de licencia y avisos de terceros. No encontre registro de marca "STICK FIGHT" a nombre de Landfall ni una politica de fan content de Landfall: no confirmado.

## Recomendaciones

### Estrategia general de arte

- **Recomendado:** Arte procedural en Godot como base: stickmen con Line2D o _draw, plataformas con Polygon2D/StyleBoxFlat, efectos con GPUParticles2D, glow y shaders. IA solo para fondos y material de marketing.
- **Por que:** Encaja con el estilo minimalista, no depende de suscripciones, el agente lo puede producir entero por codigo, es coherente por construccion y es obra humana protegible. El ragdoll activo ya obliga a dibujar las extremidades desde los cuerpos fisicos.
- **Alternativas:** Pixel art con PixelLab (12-50 USD/mes) si se prefiere ese estilo; packs Kenney Abstract Platformer como relleno temporal.

### Herramienta para fondos por capas

- **Recomendado:** Higgsfield via MCP oficial o CLI (Nano Banana Pro, GPT Image 2 o FLUX.2), generando cada capa por separado y quitando fondo a las capas medias; reescalar a 1920x1080 o 3840x1080.
- **Por que:** El usuario ya apunto a Higgsfield, tiene MCP y CLI oficiales operables por el agente y sus terminos no restringen el uso comercial. Los fondos toleran bien la variabilidad de la IA.
- **Alternativas:** Recraft raster con un estilo guardado (create_style) para mas consistencia; fondos 100% procedurales con degradados y siluetas Polygon2D (costo cero).

### Sprites de armas e iconos de UI

- **Recomendado:** SVG: escritos a mano por el agente para siluetas simples, o generados con Recraft (plan de pago) via MCP. Importar con SVG > Scale 2-4.
- **Por que:** SVG trae transparencia real sin halos, escala con el zoom de camara y pesa poco. Recraft es el unico de la lista con vector nativo. El plan gratis de Recraft no da derechos comerciales.
- **Alternativas:** Higgsfield + Image Background Remover (riesgo de halos en formas finas); Kenney para iconos genericos.

### Iconos de botones de mando

- **Recomendado:** Kenney Input Prompts v1.5a (CC0, PNG y SVG).
- **Por que:** Cubre Xbox, PlayStation, Switch, Steam Deck y teclado/raton en un solo pack, sin atribucion.
- **Alternativas:** Xelu (CC0) desde thoseawesomeguys.com/prompts.

### Generacion 3D con IA

- **Recomendado:** No usarla en este proyecto.
- **Por que:** Sobreingenieria para siluetas planas; anade Blender o SubViewport al pipeline; los modelos locales piden 24-29 GB de VRAM y los servicios en la nube cobran o imponen CC BY en el plan gratis.
- **Alternativas:** Si mas adelante se quiere un arma con volumen: Meshy Pro (GLB) y render con SubViewport transparente en Godot.

### Efectos de sonido

- **Recomendado:** jsfxr por npm (generados por script) para saltos, disparos, pickups y UI; Kenney Impact Sounds e Interface Sounds para golpes y menus; Sonniss GDC para explosiones y armas realistas. Exportar WAV mono 44.1 kHz 16 bits y envolver variantes en AudioStreamRandomizer.
- **Por que:** Todo gratis, con licencias que no exigen atribucion, y jsfxr es automatizable desde la terminal con Node 24.
- **Alternativas:** ElevenLabs SFX Starter (6 USD/mes) para sonidos especificos; ChipTone para retoque manual; Freesound filtrando CC0.

### Musica

- **Recomendado:** Empezar con pistas CC BY 4.0 de incompetech o CC0/CC-BY de OpenGameArt en Ogg Vorbis con loop activado en la importacion.
- **Por que:** Licencias claras y estables, sin obligacion de declarar IA. Los terminos de Suno cambiaron en septiembre de 2026 y Udio no permite descargas.
- **Alternativas:** Suno de pago, usando solo descargas permitidas y declarandolo en Steam e itch.io; componer musica propia.

### Buses de audio

- **Recomendado:** Master con tres hijos: Music, SFX y UI, guardado en res://default_bus_layout.tres, con sliders de volumen en opciones.
- **Por que:** Estructura estandar y minima; permite bajar musica sin tocar efectos y anadir un limitador en Master.
- **Alternativas:** Separar SFX en Weapons, Impacts y Ambience si la mezcla se complica.

### Ajustes de proyecto para render y escalado

- **Recomendado:** Renderer Forward+ (o Mobile), viewport 1920x1080, stretch mode canvas_items, aspect expand, HDR 2D activado, WorldEnvironment modo Canvas con Glow, HUD en CanvasLayer aparte, Line2D con antialiased, compresion Lossless.
- **Por que:** Es la configuracion que la documentacion recomienda para escritorio no pixel-art y la que habilita glow selectivo; la RTX 4050 la mueve sin problema.
- **Alternativas:** Aspect keep si se quiere area visible identica para todos; Compatibility si se apunta a web o equipos muy viejos, renunciando a MSAA 2D y a parte del glow.

### Nombre e identidad del juego

- **Recomendado:** Titulo original sin 'Stick Fight' ni 'Smash'; niveles, paleta, HUD y sonidos propios; describirlo como 'platform fighter con fisicas'.
- **Por que:** Las mecanicas son libres, pero nombre, logo y look-and-feel son lo que genera reclamos; Nintendo es agresiva con su marca y el nombre en Steam se bloquea tras la revision.
- **Alternativas:** Consultar a un abogado de propiedad intelectual antes de un lanzamiento comercial en Steam.

### Orden de publicacion

- **Recomendado:** Primero itch.io (gratis) con la etiqueta de IA correcta; Steam despues, cuando el juego tenga identidad propia.
- **Por que:** Steam cuesta 100 USD, exige papeleo fiscal y bancario y unas 6 semanas minimas de plazos.
- **Alternativas:** Solo distribucion privada entre amigos mientras sea un clon de aprendizaje.

### Registro de licencias y creditos

- **Recomendado:** Mantener desde el dia 1 un archivo de creditos con cada asset: origen, autor, licencia, URL, y si fue generado con IA y con que herramienta y plan; mostrarlo en una pantalla de creditos junto a la licencia de Godot.
- **Por que:** Lo exigen CC BY, la licencia MIT de Godot, el Content Survey de Steam y la etiqueta de itch.io; reconstruirlo al final es propenso a errores.
- **Alternativas:** Usar solo assets CC0 y procedurales para reducir el registro al minimo.

## Hallazgos

### 1. Higgsfield - MCP oficial

Higgsfield tiene un servidor MCP OFICIAL alojado en https://mcp.higgsfield.ai/mcp, con autenticacion OAuth por navegador y sin API key.

La pagina oficial higgsfield.ai/mcp muestra el endpoint, opciones de conexion para Claude / Claude Code / CLI / ChatGPT y '30+ models for image and video generation', 'no API key required'. Comando para Claude Code segun guia de terceros (techsy.io): claude mcp add --transport http --scope user higgsfield https://mcp.higgsfield.ai/mcp ; luego /mcp dentro de Claude Code para completar OAuth. En claude.ai/Desktop: Settings > Connectors > Add custom connector y pegar la URL. Fecha de lanzamiento reportada por terceros: 2026-04-30. La lista exacta de tools es contradictoria entre fuentes (una dice 5 tools: generate_image, generate_video, create_character, get_generation_status, list_characters con 7 modelos; otra anade upscale, quitar fondo, outpaint y audio): verificar con /mcp al conectar.

- Fuente: https://higgsfield.ai/mcp
- Confianza: high

### 1. Higgsfield - requisito de plan para el MCP

No pude confirmar en fuente primaria si el MCP exige plan de pago; fuentes de terceros se contradicen.

Un resumen de terceros dice 'MCP requires a paid Higgsfield plan; the cheapest entry is Starter at $19/month billed annually for 270 credits' y cita un articulo del help center de Higgsfield actualizado 2026-08-01; otro dice que las cuentas nuevas traen creditos gratis para probar. Las URLs del help center que encontre devolvieron 404 y higgsfield.ai/pricing no renderiza por fetch. Cada generacion consume creditos del plan de la cuenta.

- Fuente: https://creatify.ai/blog/what-is-higgsfield-mcp-what-it-does-what-it-costs-and-how-to-use-it
- Confianza: low

### 1. Higgsfield - CLI oficial

Existe un CLI oficial (repo github.com/higgsfield-ai/cli, licencia MIT) instalable en Windows con npm, que genera imagen, video, 3D y audio desde la terminal.

Instalar: npm install -g @higgsfield/cli . Login: higgsfield auth login . Uso: higgsfield generate create <modelo> --prompt "..." --wait [--json] ; flags --aspect_ratio (16:9, 3:4, 9:16), --resolution (2k, 1080p, 720p), --wait-timeout, --wait-interval. Modelos de imagen listados en el README (23): Nano Banana Pro, Nano Banana 2, Nano Banana 2 Lite, FLUX.2, Flux Kontext, GPT Image 2, GPT Image 2.5, Higgsfield Soul V2, Seedream 4.5, Seedream V5 Lite, Grok Image, Recraft V4.1, Z Image, Kling O1 Image, Outpaint, Image Background Remover, etc. 3D (5): Text to 3D, Image to 3D, Multi-Image to 3D, 3D Objects, 3D Rigging. Audio (5): Seed Audio 1.0, Sonilo Music, Mirelo Text to Audio, Text to Speech, Inworld TTS. El README no documenta costos en creditos ni como descargar a una ruta local (usar --json y descargar la URL devuelta). Util para uso headless: el MCP necesita OAuth interactivo.

- Fuente: https://github.com/higgsfield-ai/cli
- Confianza: high

### 1. Higgsfield - precios

Planes reportados por terceros (no confirmados en la pagina oficial): Starter ~19 USD/mes (anual) con 270 creditos; Plus 47 USD/mes anual o 59 mensual con 1,200 creditos; Ultra 99 anual o 129 mensual con 3,000 creditos.

Nano Banana Pro ~2 creditos por imagen (~0.07 USD/imagen en Starter). El plan gratis aparece como 0 creditos, 150/mes o 10/dia segun la fuente: contradictorio. La pagina oficial https://higgsfield.ai/pricing carga los precios dinamicamente y no pude leerlos. El usuario debe abrirla y confirmar.

- Fuente: https://creatify.ai/blog/higgsfield-pricing-(2026)-plans-and-what-you-ll-actually-pay
- Confianza: low

### 1. Higgsfield - propiedad y uso comercial

Segun el help center oficial, Higgsfield no reclama propiedad de inputs ni outputs y el uso comercial no esta ligado a un plan concreto; el plan gratis anade marca de agua.

Texto: 'Higgsfield does not claim ownership of your inputs or outputs'; 'The Terms of Use do not tie commercial use rights to a specific plan'. Marcas de agua incrustadas en la generacion en el plan gratis; planes de pago descargan sin marca. Higgsfield conserva licencia limitada no exclusiva para operar el servicio y puede usar el contenido para entrenar modelos salvo plan Enterprise; la licencia termina al borrar contenido o cuenta. Nota: los modelos subyacentes son de terceros (Google, OpenAI, Black Forest Labs, etc.).

- Fuente: https://higgsfield.ai/creator-hub/help-center/account-and-privacy/who-owns-my-generations-and-can-i-use-them-commercially
- Confianza: high

### 1. Higgsfield - transparencia, resolucion y formatos

Higgsfield ofrece quitar fondo con alfa (PNG transparente) y upscale, pero no confirme generacion nativa con canal alfa.

El CLI expone los modelos 'Image Background Remover' y 'Video Background Remover'. Resoluciones por flag en CLI: 2k, 1080p, 720p; se pide por relacion de aspecto, no por pixeles exactos (hay que recortar/redimensionar despues). Upscale con Topaz 2x-16x segun resultados de busqueda. Entradas JPEG/PNG/WebP. Formatos exactos de salida por modelo no confirmados.

- Fuente: https://higgsfield.ai/higgsfield-layers
- Confianza: medium

### 1. Higgsfield - para que sirve en este juego

Sirve para fondos ilustrados por capas, key art, capsulas de tienda, pantalla de titulo y clips de trailer; no sirve para tiles/plataformas de medidas exactas, hojas de sprites consistentes, iconos UI pixel-precisos ni animacion de stickmen.

Valoracion propia a partir de capacidades confirmadas: es un agregador orientado a imagen/video de marketing (UGC, ads, motion). Limitaciones practicas para assets de juego: sin alfa nativo (hay que pasar por quitar-fondo, que deja halos en formas finas), sin control de tamano en pixeles, sin garantia de consistencia de estilo entre generaciones salvo usando referencias. Flujo recomendado para parallax: generar cada capa por separado (cielo opaco, montanas lejanas, estructuras medias) con el mismo prompt de estilo y paleta, quitar fondo a las capas medias, y redimensionar a 1920x1080 o 3840x1080.

- Fuente: https://higgsfield.ai/mcp
- Confianza: medium

### 2. Recraft

Recraft genera SVG vectorial nativo y tiene MCP oficial remoto en https://mcp.recraft.ai/mcp; las imagenes del plan gratis son propiedad de Recraft y no tienen licencia comercial.

Comando Claude Code: claude mcp add --transport http recraft https://mcp.recraft.ai/mcp . Tools: generate_image (raster o vector), vectorize_image, remove_background, replace_background, image_to_image, create_style, crisp_upscale, creative_upscale. El repo local (npm @recraft-ai/mcp-recraft-server, MIT) esta deprecado y archivado el 2026-07-13 en favor del remoto. Requiere creditos de pago. Propiedad (https://www.recraft.ai/pricing): 'Images generated on the Free plan are owned by Recraft... not licensed for commercial use'; 'Paid plans grant you full ownership and commercial rights'. Precios segun terceros: Basic 12 USD/mes 1,000 creditos; Pro desde 20 USD/mes 2,000 creditos; API ~0.04 USD raster y ~0.08 USD vector por imagen (no confirmado en pagina oficial).

- Fuente: https://github.com/recraft-ai/mcp-recraft-server
- Confianza: high

### 2. PixelLab

PixelLab es especialista en pixel art y tiene MCP oficial en https://api.pixellab.ai/mcp con token Bearer.

Comando: claude mcp add pixellab https://api.pixellab.ai/mcp -t http -H "Authorization: Bearer YOUR_SECRET" . Tools: Create Character (4 u 8 direcciones), Animate Character, Top-Down Tileset (Wang), Sidescroller Tileset (plataformas 2D), Isometric Tiles, Map Objects (fondo transparente, se borran a las 8 h), Raw Images. Precios segun terceros (cutout.pro): Pixel Apprentice 12 USD/mes (2,000 generaciones), Pixel Artisan 24 USD/mes (hasta 400x400 px), Pixel Architect 50 USD/mes (10,000). Solo encaja si el juego adopta pixel art; no para estilo vectorial limpio.

- Fuente: https://www.pixellab.ai/mcp
- Confianza: high

### 2. Scenario, Ludo.ai, Layer

Scenario (desde 15 USD/mes, MCP en mcp.scenario.com, entrenamiento de LoRA propios) y Ludo.ai (Indie 20 USD/mes; API y MCP solo en Pro 50 USD/mes) son plataformas de assets de juego; Layer cobra por uso y esta orientado a estudios.

Scenario: Starter 15 USD/mes con 1,500 compute units, Pro 45 USD/mes (https://help.scenario.com/en/articles/pricing-plans/); punto fuerte: entrenar un modelo de estilo propio para consistencia. Ludo.ai (fuente propia de marketing https://ludo.ai/compare/best-ai-sprite-generators): sprites, tiles, iconos, UI, 3D, musica y SFX; licencia mundial para uso personal y comercial. Layer: ~0.06 USD por Creative Unit, ~0.8 CU por imagen. Ninguna es necesaria para un juego de stickmen.

- Fuente: https://docs.scenario.com/get-started/mcp/mcp
- Confianza: medium

### 2. Retro Diffusion

Retro Diffusion ofrece una extension de Aseprite de pago unico (20 USD Lite, 65 USD completa) que genera pixel art en local, y una web por creditos.

Web: desde 5 USD por 250 creditos, 50 creditos gratis. Fuente de terceros. Solo pixel art. La generacion local dependeria de la VRAM de la RTX 4050 de portatil (no verificado el requisito).

- Fuente: https://app.cinevva.com/guides/ai-pixel-art-generators
- Confianza: medium

### 2. Leonardo y Midjourney

Leonardo tiene MCP oficial (https://mcp.leonardo.ai/v1/mcp con API key y plan de API); Midjourney no tiene API oficial, asi que no es automatizable por el agente.

Leonardo: planes de pago desde 12 USD/mes con generaciones privadas y derechos comerciales; API de pago por uso aparte. Midjourney: 10/30/60/120 USD/mes, uso comercial para suscriptores, empresas con mas de 1M USD de ingresos necesitan Pro o Mega (fuente de terceros https://eesel.ai/blog/midjourney-pricing; la pagina oficial de terminos devolvio 403).

- Fuente: https://docs.leonardo.ai/docs/connect-to-leonardoai-mcp
- Confianza: medium

### 3. Meshy

Meshy: plan gratis con 100 creditos/mes y assets bajo CC BY 4.0; Pro con 1,000 creditos/mes, propiedad privada y API; exporta .glb, .fbx, .obj, .usdz, .stl, .blend.

Gratis: se puede vender pero hay que acreditar a Meshy. De pago: 'you own all assets you create with Meshy'. Precio Pro 20 USD/mes segun terceros (costbench). Costo en creditos por generacion no confirmado.

- Fuente: https://www.meshy.ai/pricing
- Confianza: high

### 3. Tripo y Rodin

Tripo: plan gratis con 300 creditos/mes, modelos publicos CC BY 4.0; Pro 19.9 USD/mes; exporta GLB, FBX, OBJ, USD, STL, 3MF. Rodin (Hyper3D): de gratis a 120 USD/mes.

Fuentes de terceros (la pagina oficial de Tripo devolvio 403). Hay contradiccion sobre si el plan gratis de Tripo permite uso comercial: asumir que no sin suscripcion. Rodin: Education 12, Creator 24, Business 120 USD/mes (https://costbench.com/software/ai-3d-generation/rodin-hyper3d/).

- Fuente: https://costbench.com/software/ai-3d-generation/tripo-ai/
- Confianza: medium

### 3. Modelos 3D locales

Hunyuan3D 2.1 necesita 10 GB VRAM para forma y 21 GB para textura (29 GB juntos); TRELLIS.2 es MIT pero solo probado en Linux y pide minimo 24 GB VRAM. Ninguno corre en una RTX 4050 de portatil.

TRELLIS.2 (https://github.com/microsoft/TRELLIS.2): 4B parametros, salida GLB con PBR, dependencias nvdiffrast/nvdiffrec con licencia propia de NVIDIA. Hunyuan3D 2.1 soporta Windows; su licencia es la 'Tencent Hunyuan 3D 2.1 Community License' cuyas restricciones no verifique. Inferencia mia: la RTX 4050 de portatil tiene 6 GB de VRAM.

- Fuente: https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1
- Confianza: high

### 3. Flujo 3D a sprite 2D

Convertir un GLB en sprite 2D se hace en Blender (camara ortografica + Film > Transparent) o en Godot con un SubViewport con own_world_3d y transparent_bg, capturando con get_texture().get_image().

Godot: SubViewport { own_world_3d = true, transparent_bg = true, render_target_update_mode = Once/Always } con Camera3D ortogonal; capturar tras 'await RenderingServer.frame_post_draw' y guardar con get_texture().get_image().save_png(ruta). Si se quieren sombras 3D, positional_shadow_atlas_size > 0. Para este juego es sobreingenieria: las armas son siluetas planas que un SVG resuelve mejor y mas rapido.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/rendering/viewports.html
- Confianza: high

### 4. Kenney

Todos los assets de kenney.nl son CC0: uso comercial sin atribucion obligatoria; no se puede usar el logo de Kenney.

Packs verificados: Input Prompts (https://kenney.nl/assets/input-prompts) 1,500 archivos, v1.5a, PNG + SVG + spritesheets + fuentes, cubre Xbox 360/One/Series, PlayStation 1-5, Switch/Switch 2, Steam Deck, teclado y raton, tactil. Particle Pack (https://kenney.nl/assets/particle-pack) 80 PNG de 512x512 para humo, chispas, destellos. Impact Sounds (https://kenney.nl/assets/impact-sounds) 130 archivos de golpes/foley. Abstract Platformer (https://kenney.nl/assets/abstract-platformer) 370 archivos de tiles y personajes geometricos. Kenney Fonts (https://kenney.nl/assets/kenney-fonts) CC0, estilo pixel. Interface Sounds: 100 sonidos de UI segun la Asset Library de Godot.

- Fuente: https://kenney.nl/support
- Confianza: high

### 4. Xelu prompts

El pack 'Free Keyboard and Controllers Prompts' de Xelu es CC0, libre para proyectos personales y comerciales.

Autor Nicolae Berbece (Xelu), actualizado por Paul Paun en 2021. La copia en OpenGameArt (https://opengameart.org/content/free-keyboard-and-controllers-prompts-pack, zip de 4.2 MB) quito algunos iconos con marcas registradas; el pack completo esta en la web del autor.

- Fuente: https://thoseawesomeguys.com/prompts/
- Confianza: high

### 4. OpenGameArt e itch.io

En OpenGameArt, para un juego comercial de codigo cerrado solo conviene CC0, CC-BY y OGA-BY; evitar CC-BY-SA y GPL.

Formato de credito sugerido: "[Asset] by [Autor] licensed [Licencia]: [URL]". CC-BY tiene clausula anti-DRM que puede chocar con tiendas; OGA-BY la elimina. En itch.io cada pack trae su propia licencia: leerla una por una.

- Fuente: https://opengameart.org/content/faq
- Confianza: high

### 4. Fuentes Google Fonts

Las fuentes de Google Fonts son de codigo abierto (mayoria SIL OFL 1.1) y pueden empaquetarse en un juego comercial incluyendo el archivo de licencia de cada fuente.

No pude leer la FAQ (la pagina no entrega contenido por fetch); afirmacion basada en conocimiento general. Verificar la licencia concreta en la pagina de cada fuente y guardar su OFL.txt en el proyecto. Godot importa .ttf/.otf/.woff2 directamente.

- Fuente: https://fonts.google.com/faq
- Confianza: low

### 5. jsfxr

jsfxr esta bajo Unlicense (dominio publico), tiene web en https://sfxr.me y paquete npm con herramienta de linea de comandos sfxr-to-wav.

npm i jsfxr . Presets: pickupCoin, laserShoot, explosion, powerUp, hitHurt, jump, blipSelect, synth, tone, click, random. Permite que el agente genere WAVs por script con Node 24 sin intervencion humana. El README no declara explicitamente los derechos sobre los sonidos generados.

- Fuente: https://github.com/chr15m/jsfxr
- Confianza: high

### 5. ChipTone, Bfxr, LabChirp

ChipTone es gratis (navegador, Windows, macOS) y sus sonidos son CC0 para cualquier uso comercial.

Texto: 'All sounds created using ChipTone are FREE to use for any purpose, commercial or otherwise, under the CC0 licence'. Bfxr es gratis y de codigo abierto; LabChirp es freeware para Windows con licencia propietaria (ambos segun alternativeto.net, confianza media).

- Fuente: https://sfbgames.itch.io/chiptone
- Confianza: high

### 5. Freesound

Freesound exige cuenta para descargar; solo los sonidos CC0 y CC BY sirven para un juego comercial, los CC BY-NC no.

Atribucion CC BY: nombre del sonido, usuario, enlace y licencia; se puede agrupar en una pantalla de creditos. Existe la licencia retirada Sampling+ en sonidos viejos: evitarla. Filtrar la busqueda por licencia CC0.

- Fuente: https://freesound.org/help/faq/
- Confianza: high

### 5. Sonniss GDC

El bundle GameAudioGDC de Sonniss es gratis, libre de regalias, de uso comercial y sin atribucion; prohibe usarlo para entrenar IA.

8 colecciones de 2015 a 2024, cada ano en 5-14 partes ZIP (decenas de GB; tamano total no indicado en la pagina). Descarga directa, torrent o mirrors. Conviene bajar solo un ano y buscar por nombre de archivo.

- Fuente: https://sonniss.com/gameaudiogdc
- Confianza: high

### 5. ElevenLabs SFX

El generador de efectos de ElevenLabs produce clips de hasta 30 s; el plan gratis es solo para uso personal y los planes de pago (desde 6 USD/mes) dan uso comercial libre de regalias.

Free: 10k creditos, MP3 44.1 kHz. Starter 6 USD/mes: 30k creditos. Creator 22 USD/mes: 121k creditos, MP3 + WAV 48 kHz y loop sin costuras. Pro 99 USD/mes. MCP oficial: el repo local github.com/elevenlabs/elevenlabs-mcp (MIT) esta deprecado y archivado el 2026-08-20 en favor del MCP alojado https://api.elevenlabs.io/v1/mcp; no confirme que el alojado exponga efectos de sonido.

- Fuente: https://elevenlabs.io/sound-effects
- Confianza: high

### 5. Musica libre

La musica de Kevin MacLeod (incompetech) es CC BY 4.0 y puede usarse en videojuegos comerciales con credito.

Formato exacto: "Titulo Kevin MacLeod (incompetech.com) Licensed under Creative Commons: By Attribution 4.0". Existe una Standard License de pago sin atribucion (precio no visible).

- Fuente: https://incompetech.com/music/royalty-free/faq.html
- Confianza: high

### 5. Suno

Segun los Terminos de Suno (actualizados 2026-08-10, vigentes desde 2026-09-03), el plan gratis solo permite uso personal no comercial, y los suscriptores de pago solo pueden explotar comercialmente el output obtenido mediante una descarga permitida, con numero de descargas limitado por plan.

Suno cede sus derechos sobre el Output a suscriptores Pro/Premier sujeto a los terminos. Prohibido quitar huellas, marcas de agua o metadatos. Sin requisito de atribucion. Contexto: cambios tras el acuerdo con Warner Music Group. Precio de los planes no verificado en esta sesion.

- Fuente: https://suno.com/terms
- Confianza: high

### 5. Udio

Udio desactivo las descargas para todos los usuarios tras su acuerdo con Universal Music Group y se reorienta a plataforma cerrada; no es viable para musica de un juego.

Acuerdo anunciado a fines de octubre de 2025; hubo una ventana de 48 h para descargar. No confirme el estado exacto en octubre de 2026.

- Fuente: https://www.digitalmusicnews.com/2025/11/03/umg-udio-vexing-questions-swirl/
- Confianza: medium

### 5. Formatos de audio en Godot

La documentacion de Godot recomienda WAV para efectos cortos y repetitivos, y Ogg Vorbis para musica, voz y efectos largos.

Opciones de importacion WAV: Force 8 Bit, Force Mono, Max Rate, Trim, Normalize, Loop Mode (Forward/Ping-Pong/Backward), Compress Mode (PCM, IMA ADPCM, Quite OK Audio). Ogg/MP3: Loop, Loop Offset, BPM, Beat Count, Bar Beats. Consejos: 24 bits no aporta nada audible; mono para SFX posicionales; aplicar reverb con efectos de bus en vez de hornearlo.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_audio_samples.html
- Confianza: high

### 5. Buses de audio en Godot

El layout de buses se guarda en res://default_bus_layout.tres; los reproductores referencian el bus por nombre; AudioStreamRandomizer aplica variacion aleatoria de tono y volumen.

Estructura sugerida: Master <- Music, SFX, UI. No llegar a 0 dB en Master (clipping); cada 6 dB duplica o reduce a la mitad la amplitud; inaudible entre -60 y -80 dB. Godot desactiva solo los buses en silencio. AudioStreamPlayer2D panea segun posicion en pantalla (https://docs.godotengine.org/en/stable/tutorials/audio/audio_streams.html). Volumen por codigo con AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(v)) (API conocida, no releida en esta sesion).

- Fuente: https://docs.godotengine.org/en/stable/tutorials/audio/audio_buses.html
- Confianza: high

### 6. Stickmen con Line2D y _draw

Line2D permite grosor, joint_mode y cap modes redondos y una propiedad antialiased; _draw() ofrece draw_line, draw_polyline, draw_circle y draw_arc y se refresca con queue_redraw().

Line2D: points, width, width_curve, default_color, gradient, joint_mode (Sharp/Bevel/Round), begin_cap_mode/end_cap_mode (Round), round_precision, antialiased, closed; metodos add_point, set_point_position, remove_point, clear_points. Para un ragdoll: un Line2D por extremidad actualizado cada frame con las posiciones de los RigidBody2D, o un unico nodo con _draw(). Custom drawing: https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html . Los trails de armas y dashes se hacen con un Line2D al que se anaden puntos y se recortan los viejos, con width_curve y gradient hacia alfa 0.

- Fuente: https://docs.godotengine.org/en/stable/classes/class_line2d.html
- Confianza: high

### 6. Antialiasing 2D

El MSAA 2D (Rendering > Anti Aliasing > Quality > MSAA 2D) solo existe en Forward+ y Mobile, no en Compatibility; la doc recomienda usar primero la propiedad antialiased de Line2D.

MSAA 2D suaviza bordes de geometria (lineas, poligonos) y bordes de sprites que tocan el limite de la textura; no afecta el interior de texturas, shaders ni fuentes.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/2d/2d_antialiasing.html
- Confianza: high

### 6. Glow en 2D

Para glow en 2D hay que activar Rendering > Viewport > HDR 2D, anadir un WorldEnvironment con Background Mode = Canvas y Glow activado, y subir Modulate por encima de 1 (valores RAW) en lo que deba brillar.

Propiedades de Glow: Intensity, Bloom (> 0 para que se vea), HDR Threshold, Blend Mode (Additive, Screen, Softlight, Replace, Mix), Levels. Para que el HUD no brille, ponerlo en un CanvasLayer y limitar con Background > Canvas Max Layer. Funciona en Forward+ y Mobile; Compatibility usa otra implementacion con menos propiedades. HDR 2D tiene costo de rendimiento. Requiere reiniciar el editor tras activar el ajuste.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html
- Confianza: high

### 6. Particulas

GPUParticles2D con ParticleProcessMaterial es la opcion recomendada; CPUParticles2D no recibira funciones nuevas.

Para golpes: one_shot = true, explosiveness = 1.0, amount 12-40, lifetime 0.3-0.8 s, local_coords = false. Texturas: PNG del Kenney Particle Pack o un circulo generado. Flipbook: CanvasItemMaterial con Particle Animation. Conversion entre CPU y GPU desde el menu del nodo en la barra del editor. Los valores numericos son sugerencia mia.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/2d/particle_systems_2d.html
- Confianza: high

### 6. Luces 2D y CanvasModulate

CanvasModulate oscurece la escena como color ambiente; PointLight2D, DirectionalLight2D y LightOccluder2D dan luces y sombras; un Sprite2D con mezcla aditiva es la alternativa barata.

Filtro de sombras: None, PCF5, PCF13. Luces grandes cuestan mas porque afectan mas pixeles. Para destellos de disparo y explosiones usar sprite aditivo (CanvasItemMaterial blend_mode = Add) en vez de PointLight2D.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html
- Confianza: high

### 6. Parallax2D

Parallax2D es el nodo recomendado sobre ParallaxBackground/ParallaxLayer; la textura debe ser igual o mayor que el viewport antes de fijar repeat_size y no debe estar centrada en (0,0).

Propiedades: scroll_scale (< 1 lejos, 1 igual a camara, > 1 cerca), scroll_offset, repeat_size, repeat_times (subirlo si Camera2D.zoom baja de 1), autoscroll, limit_begin/limit_end, follow_viewport, ignore_camera_scroll, screen_offset. El lienzo de repeticion empieza en (0,0) y crece hacia abajo y a la derecha: en Sprite2D desactivar Centered. En un juego con camara que aleja (estilo Smash) hay que subir repeat_times o usar fondos mas grandes.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/2d/2d_parallax.html
- Confianza: high

### 6. Shaders canvas_item

Los shaders 2D son shader_type canvas_item; la pantalla se lee con un sampler con hint_screen_texture; en godotshaders.com cada shader elige entre CC0, MIT o GPL v3.

Built-ins: COLOR, TEXTURE, UV, SCREEN_UV, TEXTURE_PIXEL_SIZE, TIME; render modes blend_mix, blend_add, unshaded, light_only (https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/canvas_item_shader.html). La licencia de godotshaders solo cubre el codigo, no las imagenes de muestra; evitar los GPL v3 en un juego cerrado. Flash blanco: COLOR.rgb = mix(COLOR.rgb, vec3(1.0), flash) con un uniform animado por Tween. Paquete listo: Juice Shaders Lite (hit_flash, outline, dissolve), MIT, v1.0 actualizado 2026-06-17, declarado para Godot 4.2 (https://godotengine.org/asset-library/asset/5212); compatibilidad con 4.7 no probada, pero son shaders canvas_item simples.

- Fuente: https://godotshaders.com/license/
- Confianza: high

### 7. Importacion de imagenes

Para 2D la compresion por defecto y recomendada es Lossless; VRAM Compressed debe evitarse en 2D por artefactos; Mipmaps > Generate esta desactivado por defecto y solo conviene si la camara aleja de forma notable.

Mipmaps suman ~33% de memoria. Fix Alpha Border activado por defecto (evita halos oscuros en bordes transparentes). SVG: opcion SVG > Scale (1.0 = tamano original), soporte limitado, el texto debe convertirse a trazados. Size Limit recorta en importacion. PNG limitado a 8 bits por canal; JPEG sin transparencia; WebP con transparencia. Filtro y repeat ya no son opciones de importacion: se fijan por CanvasItem con un ajuste de proyecto por defecto. La doc no indica un tamano maximo de textura.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html
- Confianza: high

### 7. Filtro de textura y tamanos

El filtro por defecto de 2D se cambia en Project Settings > Rendering > Textures > Canvas Textures > Default Texture Filter (rendering/textures/canvas_textures/default_texture_filter); Linear Mipmap sirve cuando los sprites se reducen dinamicamente.

Opciones: Nearest, Linear (defecto), Nearest Mipmap, Linear Mipmap. Fuente: foro oficial, no la referencia de clase. Recomendacion mia para este juego (camara con zoom dinamico): Linear Mipmap + Mipmaps > Generate en armas y fondos. Tamanos sugeridos (inferencia, no de la doc): fondo lejano 1920x1080; capas medias 2560-3840 px de ancho; stickman ~120-160 px de alto a 1080p; armas con lado largo de 128-256 px, o SVG importado a escala 2-4.

- Fuente: https://forum.godotengine.org/t/downscaling-high-resolution-asset-causes-blurry-jagged-edges/108697
- Confianza: medium

### 7. Escalado multi-resolucion

La doc de Godot recomienda para juegos de escritorio no pixel-art: tamano base 1920x1080, Stretch Mode = canvas_items y Stretch Aspect = expand.

Ajustes: display/window/size/viewport_width = 1920, viewport_height = 1080, display/window/stretch/mode = canvas_items, display/window/stretch/aspect = expand, stretch/scale = 1.0, scale_mode = fractional. Con expand hay que anclar el HUD a las esquinas con el menu Layout. Alternativa aspect = keep (barras negras) si se quiere que todos vean exactamente la misma area.

- Fuente: https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html
- Confianza: high

### 8. Mecanicas vs expresion

Las reglas y mecanicas de un juego no tienen copyright, pero el look-and-feel y las decisiones expresivas concretas si: en Tetris v. Xio (2012) un clon que copio dimensiones del tablero, colores y presentacion fue declarado infractor.

Se puede copiar: dano en porcentaje, knockback creciente, stocks, zonas de muerte, ragdoll activo, armas que caen, trampas, rondas rapidas. No se puede copiar: nombre, logo, arte, sonidos, musica, disenos de niveles concretos, personajes, tipografia e interfaz reconocible. Elementos dictados por la funcion (scenes a faire) no se protegen. Segundo precedente: Spry Fox v. Lolapps (https://en.wikipedia.org/wiki/Spry_Fox,_LLC_v._Lolapps,_Inc.), donde el juez acepto que el look and feel puede protegerse. Esto es informacion general, no asesoria legal.

- Fuente: https://www.internetandtechnologylaw.com/game-cloning-can-be-stopped/
- Confianza: high

### 8. Stick Fight: The Game

Stick Fight: The Game fue desarrollado por Landfall West y publicado por Landfall, lanzado el 2017-09-28, para 2 a 4 jugadores, con 100 niveles y editor de niveles.

No encontre un registro de marca 'STICK FIGHT' a nombre de Landfall en las busquedas (aparecen marcas ajenas como 'STICK FIGHTERS' en Justia) ni una politica publica de fan content de Landfall: ambos puntos quedan SIN CONFIRMAR. Aunque el termino sea descriptivo, un titulo casi identico puede generar reclamo por confusion o retirada de la tienda. No recrear sus 100 niveles ni extraer assets del juego.

- Fuente: https://store.steampowered.com/app/674940/Stick_Fight_The_Game/
- Confianza: high

### 8. Nintendo y 'Smash'

'SUPER SMASH BROS.' es marca registrada de Nintendo, que retira activamente fan games y mods; el genero se denomina 'platform fighter' y existen juegos comerciales del genero como Brawlhalla, Rivals of Aether y MultiVersus.

Estado de marca reportado por terceros como registrada y renovada (eventhubs.com). Evitar 'Smash' en el titulo, el logo de circulo cruzado, nombres de escenarios y movimientos, la voz del anunciador y cualquier personaje de Nintendo. En la descripcion de tienda usar 'platform fighter'; comparaciones del tipo 'inspirado en' con moderacion. No verifique el registro directamente en USPTO.

- Fuente: https://www.ssbwiki.com/Fan_game
- Confianza: medium

### 8. Steam e IA

Steam exige declarar en el Content Survey todo contenido generado con IA que se incluya en el juego y sea consumido por los jugadores; las herramientas de eficiencia (como asistentes de codigo) no son el foco de la declaracion.

Categorias: Pre-Generated (arte, sonido, narrativa, localizacion creados durante el desarrollo) y Live-Generated (generado mientras el juego corre, exige describir salvaguardas). Reescritura de la regla el 2026-01-16 segun prensa. El desarrollador promete que el juego no incluye contenido ilegal o infractor. En este proyecto: fondos, musica o SFX hechos con Higgsfield/Recraft/Suno/ElevenLabs SI se declaran; que Claude Code escriba el codigo no requiere declaracion bajo esa redaccion.

- Fuente: https://partner.steamgames.com/doc/gettingstarted/contentsurvey
- Confianza: high

### 8. Steam Direct

Publicar en Steam cuesta 100 USD por producto (recuperables tras 1,000 USD de ingresos brutos ajustados), con espera obligatoria de 30 dias tras el pago y 2 semanas minimas de pagina 'coming soon'.

Papeleo: datos fiscales (equivalente W-8BEN para no estadounidenses), cuenta bancaria, verificacion de identidad. Revision de build y tienda de 1 a 5 dias. Prohibido publicar contenido del que no se tengan derechos. El nombre se puede cambiar libremente hasta pasar la revision previa al lanzamiento (https://partner.steamgames.com/doc/store/editing/name).

- Fuente: https://partner.steamgames.com/steamdirect
- Confianza: high

### 8. itch.io

itch.io pide etiquetar con exactitud los proyectos con material de IA generativa (obligatorio para paginas de assets) y prohibe contenido que imite o se confunda con otros creadores o marcas.

Campo 'Generative AI Disclosure' con subetiquetas Graphics, Sound, Text & Dialog, Code. Sanciones: desindexado, retirada o suspension. Los reskins y clones con assets ajenos violan las guias. Publicar en itch.io es gratis.

- Fuente: https://itch.io/docs/creators/quality-guidelines
- Confianza: high

### 8. Copyright de material generado por IA

Segun el informe de la US Copyright Office del 2025-01-29, el material generado puramente por IA no es protegible por copyright y los prompts por si solos no bastan; solo se protege la aportacion humana.

Consecuencia: fondos o musica 100% IA no se pueden defender frente a copias. El codigo, el diseno de niveles, la seleccion y la edicion humana si. Conviene retocar a mano lo generado.

- Fuente: https://www.skadden.com/insights/publications/2025/02/copyright-office-publishes-report
- Confianza: high

### 8. Licencia de Godot

Godot es MIT: el juego puede ser comercial y cerrado, pero debe incluir el texto de la licencia de Godot y los avisos de terceros en algun lugar accesible.

Formas validas (basta una): pantalla de creditos, menu de licencias, salida de log, archivo incluido en la distribucion, manual impreso o enlace a godotengine.org/license. Terceros: incluir COPYRIGHT.txt de Godot renombrado a GODOT_COPYRIGHT.txt o generarlo en runtime con Engine.get_license_text(), Engine.get_license_info() y Engine.get_copyright_info().

- Fuente: https://docs.godotengine.org/en/stable/about/complying_with_licenses.html
- Confianza: high

## Herramientas

- **jsfxr** ultima en npm (no verificada) (obligatoria): Generar efectos de sonido retro en WAV por script desde la terminal (saltos, disparos, golpes, pickups, UI).
  - Instalacion: `npm i jsfxr`
  - https://github.com/chr15m/jsfxr | Unlicense, gratis
- **Kenney Input Prompts** 1.5a (obligatoria): Iconos de botones de mando y teclado para menus y tutoriales.
  - Instalacion: `Descarga manual del ZIP desde la pagina y copiar a res://assets/ui/prompts/`
  - https://kenney.nl/assets/input-prompts | CC0, gratis
- **Kenney Impact Sounds + Interface Sounds** 1.0 (obligatoria): Golpes, impactos y sonidos de menu listos para usar.
  - Instalacion: `Descarga manual del ZIP`
  - https://kenney.nl/assets/impact-sounds | CC0, gratis
- **Kenney Particle Pack** 1.0 (opcional): Texturas de particulas 512x512 para humo, chispas y destellos en GPUParticles2D.
  - Instalacion: `Descarga manual del ZIP`
  - https://kenney.nl/assets/particle-pack | CC0, gratis
- **Higgsfield MCP** servidor alojado (opcional): Generar fondos, key art y clips desde Claude Code con los modelos de imagen y video de Higgsfield.
  - Instalacion: `claude mcp add --transport http --scope user higgsfield https://mcp.higgsfield.ai/mcp`
  - https://higgsfield.ai/mcp | Consume creditos de la cuenta; planes reportados desde ~19 USD/mes (no confirmado)
- **Higgsfield CLI** ultima en npm (no verificada) (opcional): Alternativa headless al MCP: generar imagen, video, 3D y audio y quitar fondos desde la terminal.
  - Instalacion: `npm install -g @higgsfield/cli ; higgsfield auth login`
  - https://github.com/higgsfield-ai/cli | MIT; consume creditos de la cuenta
- **Recraft MCP** servidor remoto (opcional): Generar armas e iconos en SVG nativo, vectorizar y quitar fondos.
  - Instalacion: `claude mcp add --transport http recraft https://mcp.recraft.ai/mcp`
  - https://github.com/recraft-ai/mcp-recraft-server | Requiere creditos de pago; plan Basic reportado en 12 USD/mes (no confirmado)
- **PixelLab MCP** servidor alojado (opcional): Solo si se elige pixel art: personajes, tilesets de plataformas y objetos con fondo transparente.
  - Instalacion: `claude mcp add pixellab https://api.pixellab.ai/mcp -t http -H "Authorization: Bearer YOUR_SECRET"`
  - https://www.pixellab.ai/mcp | Suscripcion reportada de 12 a 50 USD/mes (no confirmado)
- **ElevenLabs Sound Effects** web; MCP alojado en https://api.elevenlabs.io/v1/mcp (opcional): Efectos de sonido por texto de hasta 30 s para sonidos que jsfxr y los packs no cubran.
  - Instalacion: `Uso por web; el MCP local elevenlabs-mcp esta deprecado`
  - https://elevenlabs.io/sound-effects | Uso comercial desde Starter 6 USD/mes; WAV 48 kHz y loops desde Creator 22 USD/mes
- **ChipTone** web y escritorio (opcional): Editor manual de efectos retro con mas control que jsfxr.
  - Instalacion: `Usar en el navegador`
  - https://sfbgames.itch.io/chiptone | Gratis; sonidos CC0
- **Xelu Controller Prompts** actualizacion 2021 (opcional): Alternativa de iconos de mando.
  - Instalacion: `Descarga manual`
  - https://thoseawesomeguys.com/prompts/ | CC0, gratis
- **Sonniss GameAudioGDC** bundles 2015-2024 (opcional): Libreria profesional de efectos (explosiones, armas, ambientes).
  - Instalacion: `Descarga manual de un ano (varias partes ZIP)`
  - https://sonniss.com/gameaudiogdc | Gratis, libre de regalias, sin atribucion; prohibido para entrenar IA
- **Juice Shaders Lite** 1.0 (declarado para Godot 4.2; no probado en 4.7) (opcional): Shaders listos de hit_flash, outline y dissolve.
  - Instalacion: `Desde la AssetLib del editor o clonando https://github.com/janeduardo19/juice-shaders-lite`
  - https://godotengine.org/asset-library/asset/5212 | MIT, gratis
- **FFmpeg** no verificada (opcional): Convertir MP3/WAV a Ogg Vorbis y normalizar o recortar audio por comando.
  - Instalacion: `winget install Gyan.FFmpeg (ID no verificado en esta sesion)`
  - https://ffmpeg.org | LGPL/GPL, gratis
- **Inkscape** no verificada (opcional): Editar o limpiar SVG de armas e iconos y convertir texto a trazados antes de importar.
  - Instalacion: `winget install Inkscape.Inkscape (ID no verificado en esta sesion)`
  - https://inkscape.org | GPL, gratis
- **Audacity** no verificada (opcional): Recortar, normalizar y hacer loops de audio a mano.
  - Instalacion: `winget install Audacity.Audacity (ID no verificado en esta sesion)`
  - https://www.audacityteam.org | GPL, gratis
- **Blender** no verificada (opcional): Solo si se usa la ruta 3D a sprite: render ortografico con fondo transparente.
  - Instalacion: `winget install BlenderFoundation.Blender (ID no verificado en esta sesion)`
  - https://www.blender.org | GPL, gratis

## Lo que debe aportar el usuario

- Decidir el estilo visual: vectorial minimalista con glow (recomendado) o pixel art; de eso depende que herramientas de IA tienen sentido.
- Elegir un nombre original para el juego que no contenga 'Stick Fight' ni 'Smash' y comprobar que este libre en Steam, itch.io, tmsearch.uspto.gov y euipo.europa.eu.
- Confirmar en higgsfield.ai/pricing (con sesion iniciada) el plan actual, sus creditos, si el plan gratis pone marca de agua y si el MCP funciona sin plan de pago; decidir si paga un plan.
- Completar el login OAuth de Higgsfield en el navegador cuando Claude Code lo pida, y autorizar cada lote de generacion que consuma creditos.
- Decidir si paga Recraft para armas e iconos en SVG con derechos comerciales, y en ese caso iniciar sesion o entregar la API key.
- Decidir la fuente de musica: pistas libres con atribucion, Suno de pago o composicion propia; elegir las pistas concretas.
- Decidir si paga ElevenLabs Starter para efectos de sonido por IA o se queda con jsfxr, Kenney y Sonniss.
- Descargar manualmente los ZIP de Kenney (Input Prompts, Impact Sounds, Interface Sounds, Particle Pack) y, si se quiere, un ano del bundle de Sonniss, y decir en que carpeta quedaron.
- Crear cuenta en freesound.org si se van a usar sonidos de ahi, y descargar solo los marcados CC0 o CC BY.
- Elegir una o dos fuentes tipograficas (titulo y HUD) en Google Fonts o Kenney Fonts y guardar su archivo de licencia.
- Definir la paleta, los colores de los stickmen y la habilidad unica de cada color, para que el arte y los efectos se disenen en consecuencia.
- Decidir donde se publica (solo amigos, itch.io, Steam) y, si es Steam, pagar los 100 USD y preparar datos fiscales, bancarios y de identidad.
- Aceptar que el arte, sonido o musica generados con IA deben declararse en Steam e itch.io, y aprobar el texto de esa declaracion.
- Revisar y aprobar visualmente cada fondo y asset generado antes de integrarlo; el agente no puede juzgar el gusto del autor.
- Consultar a un abogado de propiedad intelectual si se planea un lanzamiento comercial; lo aqui reunido es informacion general, no asesoria legal.

## Riesgos

- **El MCP de Higgsfield puede exigir plan de pago y los precios que encontre son de terceros y contradictorios.**
  - Mitigacion: Antes de planificar con Higgsfield, el usuario abre higgsfield.ai/pricing con su cuenta, confirma plan, creditos y si el MCP funciona en el plan gratis; tener Recraft o fondos procedurales como alternativa.
- **El agente puede gastar creditos de pago sin control al llamar a MCPs de generacion (Higgsfield, Recraft, ElevenLabs).**
  - Mitigacion: Fijar un presupuesto de creditos por sesion, pedir confirmacion antes de cada lote, generar primero a baja resolucion y consultar el saldo antes y despues.
- **Inconsistencia de estilo entre assets generados por IA y el arte procedural.**
  - Mitigacion: Definir una guia de estilo (paleta de 6-8 colores, grosor de linea, nivel de detalle) y pasarla en cada prompt; limitar la IA a fondos desaturados que no compitan con los stickmen; aplicar CanvasModulate o un shader de color comun.
- **Fondos sin alfa nativo: el quitar-fondo deja halos y bordes sucios.**
  - Mitigacion: Preferir SVG para todo lo que necesite transparencia; mantener Fix Alpha Border activo; generar capas sobre color plano contrastado antes de recortar.
- **Reclamo de marca o retirada de tienda por nombre o apariencia demasiado parecidos a Stick Fight o Smash Bros.**
  - Mitigacion: Nombre y logo originales, niveles propios, HUD propio; buscar el nombre elegido en USPTO, EUIPO y Steam antes de publicar; no usar assets extraidos de ningun juego.
- **No confirme si Landfall tiene marca registrada 'STICK FIGHT' ni politica de fan content.**
  - Mitigacion: El usuario busca en tmsearch.uspto.gov y euipo.europa.eu; ante la duda, tratar el nombre como protegido.
- **El material 100% generado por IA no tiene proteccion de copyright y debe declararse en Steam e itch.io, con posible rechazo de parte del publico.**
  - Mitigacion: Mantener la IA en elementos secundarios, retocar a mano, registrar que se genero con que herramienta y declararlo con precision.
- **Los terminos de servicios de IA cambian con frecuencia (Suno cambio en septiembre de 2026, Udio cerro descargas).**
  - Mitigacion: Guardar copia fechada de los terminos y del plan activo al generar cada asset; preferir fuentes CC0/CC BY para musica.
- **Incumplir atribuciones CC BY o colar un shader GPL v3 en un juego cerrado.**
  - Mitigacion: Archivo de creditos desde el inicio; aceptar solo CC0, MIT, CC BY y OGA-BY; revisar la licencia de cada shader de godotshaders.com.
- **Fondos muy grandes en Lossless consumen mucha VRAM y HDR 2D con glow tiene costo de rendimiento.**
  - Mitigacion: Limitar fondos a 3840 px de ancho, usar Size Limit, reutilizar capas con repeat_size, y ofrecer una opcion para desactivar glow.
- **Con camara que aleja, las texturas se ven granuladas y el parallax deja huecos.**
  - Mitigacion: Activar Mipmaps > Generate y filtro Linear Mipmap en lo que se reduzca; subir repeat_times en Parallax2D o limitar el zoom minimo de la camara.
- **Juice Shaders Lite esta declarado para Godot 4.2 y no se probo en 4.7.**
  - Mitigacion: Probarlo en un proyecto vacio o escribir los tres shaders a mano, que son de pocas lineas.
- **Varias cifras de precios (PixelLab, Recraft, Tripo, Midjourney, Leonardo) provienen de agregadores y pueden estar desactualizadas.**
  - Mitigacion: Confirmar en la pagina oficial de cada herramienta antes de pagar.

## Verificacion adversarial

- **[confirmed]** 1. Higgsfield ofrece un servidor MCP oficial alojado en https://mcp.higgsfield.ai/mcp, publicado en higgsfield.ai/mcp, que se conecta con OAuth y no requiere API key.
  - Correccion: Confirmado en fuentes oficiales (higgsfield.ai/mcp: 'no API key required'; help center: 'MCP connects through OAuth authorization, no API key is needed'; unica URL oficial mcp.higgsfield.ai/mcp). MATICES QUE EL INVESTIGADOR DEJO COMO DUDA Y SI ESTAN EN FUENTE OFICIAL: (a) el help center dice que se requiere una suscripcion de pago activa ('An active paid subscription is required'); cuenta gratis no sirve para MCP. (b) Todo lo generado por MCP/CLI descuenta creditos 'regardless of your plan'; los beneficios 'Unlimited' y generaciones gratis solo aplican en la web higgsfield.ai. (c) La pagina oficial NO muestra el comando 'claude mcp add'; para Claude Code la via oficial documentada es el CLI (npm i -g @higgsfield/cli + higgsfield auth login). El comando 'claude mcp add --transport http --scope user higgsfield https://mcp.higgsfield.ai/mcp' viene de guias de terceros, aunque su sintaxis es valida segun la doc de Claude Code (luego /mcp para OAuth). (d) Precio 'desde ~19 USD/mes' solo en terceros (creatify.ai: Starter 19 USD/mes facturado anual, 270 creditos); la pagina higgsfield.ai/pricing no se pudo leer (renderizado JS). Confianza en precio: baja.
  - Fuente: https://higgsfield.ai/creator-hub/help-center/integrations/how-do-i-connect-higgsfield-to-ai-agent
- **[confirmed]** 2. El servidor MCP oficial remoto de Recraft es https://mcp.recraft.ai/mcp y se anade a Claude Code con 'claude mcp add --transport http recraft https://mcp.recraft.ai/mcp'; las imagenes del plan gratis de Recraft son propiedad de Recraft y sin licencia comercial.
  - Correccion: Confirmado: el README oficial de recraft-ai/mcp-recraft-server y la doc recraft.ai/docs/mcp-reference/remote-server dan exactamente esa URL y ese comando; autenticacion OAuth 2.0 (ejecutar /mcp en la sesion), transporte Streamable HTTP, repo con licencia MIT. Herramientas: generate_image (raster/vector), create_style, vectorize_image, image_to_image, remove_background, replace_background, crisp_upscale, creative_upscale, get_user. El uso se cobra del mismo saldo de creditos de la suscripcion de Recraft Studio (no de unidades de API). recraft.ai/pricing dice literalmente: 'Images generated on the Free plan are owned by Recraft', no licenciadas para uso comercial y visibles publicamente en la galeria. Precio Basic 12 USD/mes: solo confirmado en terceros (la pagina oficial no mostro cifras al leerla). No pude confirmar si el MCP remoto funciona con plan Free.
  - Fuente: https://www.recraft.ai/docs/mcp-reference/remote-server
- **[confirmed]** 3. La documentacion de Godot recomienda para juegos de escritorio no pixel art base 1920x1080, Stretch Mode 'canvas_items' y Stretch Aspect 'expand'.
  - Correccion: Confirmado en la pagina 'Multiple resolutions' (la version stable documenta 4.7): 'Set the base window width to 1920 and window height to 1080' (alternativa 3840x2160 para gama alta), 'Set the stretch mode to canvas_items', 'Set the stretch aspect to expand'. Ojo para un juego tipo Smash: con aspect 'expand' los jugadores en ultrawide ven mas escenario; hay que disenar camara/blast zones en coordenadas de mundo y no depender del borde de pantalla, y anclar bien los Control.
  - Fuente: https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html
- **[confirmed]** 4. En Godot 4 el glow en 2D requiere activar Rendering > Viewport > HDR 2D y un WorldEnvironment con Background Mode 'Canvas'; funciona en Forward+ y Mobile.
  - Correccion: Confirmado en lo esencial (docs 4.7, 'Environment and post-processing' > 'Using glow in 2D'): ajuste Rendering > Viewport > HDR 2D (propiedad rendering/viewport/hdr_2d; Viewport.use_hdr_2d usa framebuffer RGBA16 lineal), disponible en Forward+ y Mobile; Environment con background mode Canvas y Glow activado. MATICES: (1) 'requiere' es demasiado fuerte: la doc describe dos metodos; sin HDR 2D tambien hay glow bajando el HDR Threshold, pero con menos control. HDR 2D es el metodo que permite decidir que objeto brilla subiendo Modulate/colores por encima de 1.0. (2) Con HDR 2D el render 2D pasa a espacio lineal: los uniform sampler/color de shaders deben usar el hint source_color, el alpha blending cambia (sprites semitransparentes se ven mas, fuentes mas gruesas) y tiene coste de rendimiento. (3) Poner la UI en un CanvasLayer para que no reciba glow. (4) El renderer Compatibility si tiene glow pero con otra implementacion y propiedades ocultas; la doc no afirma HDR 2D en Compatibility (no confirmado).
  - Fuente: https://docs.godotengine.org/en/4.7/tutorials/3d/environment_and_post_processing.html
- **[confirmed]** 5. Steam exige declarar en el Content Survey cualquier contenido generado con IA incluido en el juego y consumido por los jugadores (arte, sonido, narrativa, localizacion), distinguiendo pre-generado y generado en vivo.
  - Correccion: Confirmado en Steamworks 'Content Survey': se debe declarar 'the use of AI in creating content that ships with your game, and is consumed by players. This includes content such as artwork, sound, narrative, localization, etc.'. Distingue Pre-Generated y Live-Generated (este ultimo exige describir guardrails; contenido sexual adulto generado en vivo esta prohibido). Exencion explicita: herramientas de eficiencia con IA integradas en entornos de desarrollo 'is not the focus of this section' (el codigo escrito con Claude Code no es el foco). Implica que key art/capsulas, fondos, musica o SFX hechos con Higgsfield/Recraft/ElevenLabs/Suno SI se declaran y la declaracion se muestra en la pagina de tienda.
  - Fuente: https://partner.steamgames.com/doc/gettingstarted/contentsurvey
- **[confirmed]** 6. Todos los assets de kenney.nl, incluido el pack Input Prompts de 1,500 archivos en PNG y SVG, estan bajo CC0 y pueden usarse comercialmente sin atribucion.
  - Correccion: Confirmado: kenney.nl/support dice que todos los game assets de las paginas de assets son CC0, uso comercial permitido, atribucion no requerida (opcional 'Kenney'; prohibido usar su logo). Input Prompts: version 1.5a, 1500 archivos, CC0; la knowledge base oficial confirma 'available as both PNG files (bitmap) and SVG files (vector)' (PNG en 64px y 128px) e incluye fuentes. Tambien verificados: Impact Sounds 1.0 (130 archivos, 2019), Interface Sounds 1.0 (100 archivos, 2020), Particle Pack 1.0 (80 PNG de 512x512, 2018), todos CC0. No confirme en la pagina el formato de audio (historicamente OGG). Buena practica: conservar el License.txt de cada ZIP.
  - Fuente: https://kenney.nl/support
- **[confirmed]** 7. jsfxr esta bajo Unlicense y se distribuye como paquete npm 'jsfxr' con una herramienta de linea de comandos sfxr-to-wav para generar WAV.
  - Correccion: Confirmado: el repo chr15m/jsfxr contiene el archivo UNLICENSE (dominio publico); registry.npmjs.org/jsfxr/latest da version 1.4.1 con bin {"sfxr-to-wav":"sfxr-to-wav"}; instalacion 'npm i jsfxr'. El package.json no declara campo 'license' (npm puede mostrarlo sin licencia; la licencia esta en el archivo UNLICENSE). LIMITACIONES IMPORTANTES del CLI (leidas del script): uso 'sfxr-to-wav SYNTH-DEFINITION [FILENAME.wav]' (por defecto sfxr-sound.wav); SYNTH-DEFINITION es la cadena base58 de un enlace compartido de sfxr.me, NO acepta nombres de preset; la via alternativa lee JSON con fs.readFileSync('/dev/stdin'), ruta que no existe en Windows nativo (probable fallo ENOENT; no probado); salida fija 44100 Hz y 8 bits. Recomendacion: en Windows escribir un script Node propio con la API de la libreria (require('jsfxr').sfxr, generar preset/parametros, toWave y escribir el buffer) en vez de depender del CLI. Godot importa WAV de 8 bits sin problema.
  - Fuente: https://raw.githubusercontent.com/chr15m/jsfxr/master/sfxr-to-wav
- **[confirmed]** 8. La licencia MIT de Godot obliga a incluir el texto de la licencia en el juego o su distribucion, y el motor expone Engine.get_license_text(), Engine.get_license_info() y Engine.get_copyright_info().
  - Correccion: Confirmado en 'Complying with licenses': 'the license text must be made available to the user'; formas validas: pantalla de creditos, menu de licencias, salida de log, archivo adjunto, manual impreso o enlace a godotengine.org/license. La pagina menciona los tres metodos de Engine. Ademas exige atribucion de terceros incluidos en el motor (la doc recomienda incluir COPYRIGHT.txt del repo de Godot o usar get_copyright_info/get_license_info).
  - Fuente: https://docs.godotengine.org/en/stable/about/complying_with_licenses.html
- **[refuted]** Herramienta: ElevenLabs Sound Effects; MCP alojado en https://api.elevenlabs.io/v1/mcp; el MCP local elevenlabs-mcp esta deprecado; comercial desde Starter 6 USD/mes; WAV 48 kHz y loops desde Creator 22 USD/mes.
  - Correccion: Parcialmente falso para el uso que se le quiere dar. Cierto: el MCP alojado existe en https://api.elevenlabs.io/v1/mcp (OAuth) y el repo elevenlabs/elevenlabs-mcp esta deprecado y archivado (2026-08-20). PERO el MCP alojado solo expone gestion de agentes conversacionales y text-to-speech; NO tiene herramienta de sound effects ni musica. Para SFX hay que usar la web (elevenlabs.io/sound-effects) o la API REST con API key. Precios: la pagina oficial lista Starter a 6 USD/mes y Creator a 22 USD/mes (terceros citan Starter 5 USD); licencia comercial desde Starter. La doc oficial confirma descarga MP3 44.1 kHz o WAV 48 kHz, opcion Looping y maximo 30 s, pero NO pude confirmar que WAV/loops exijan plan Creator: tratar como no verificado.
  - Fuente: https://elevenlabs.io/docs/agents-platform/operate/hosted-mcp
- **[uncertain]** Herramienta: Juice Shaders Lite 1.0 instalable desde la AssetLib del editor (asset 5212), declarado para Godot 4.2, MIT.
  - Correccion: El asset existe en la Asset Library antigua (id 5212, autor StuartEvil, v1.0, Godot 4.2, MIT, actualizado 2026-06-17; repo janeduardo19/juice-shaders-lite con 2 commits; 3 shaders canvas_item: hit_flash, outline, dissolve; carpeta addons/juice_shaders_lite/). RIESGO: Godot 4.7 integra en el editor la nueva Asset Store (store.godotengine.org); la Asset Library antigua esta declarada deprecada, pasara a solo lectura y los assets NO se migraron automaticamente. No encontre Juice Shaders Lite en la nueva Asset Store, asi que es probable que no aparezca en la pestana del editor 4.7. Instalar por git clone/ZIP y copiar addons/juice_shaders_lite/ a res://addons/. Compatibilidad con 4.7 no probada (son shaders canvas_item simples; si se activa HDR 2D revisar hints source_color). Alternativa de coste casi nulo: que el agente escriba los 3 shaders (son ~10-20 lineas cada uno).
  - Fuente: https://godotengine.org/article/introducing-the-godot-asset-store/
- **[confirmed]** Herramienta: Higgsfield CLI, npm install -g @higgsfield/cli ; higgsfield auth login ; MIT.
  - Correccion: Confirmado: registry npm @higgsfield/cli version 1.1.26, license MIT, bins 'higgsfield' y 'higgs', engines node >=14, repo github.com/higgsfield-ai/cli. La pagina oficial higgsfield.ai/cli da 'npm i -g @higgsfield/cli' y 'higgsfield auth login' (abre navegador) y skills opcionales 'npx skills add higgsfield-ai/skills'. Lista imagen (23 modelos), video (22), 3D (5) y audio (5). Consume creditos del plan; para MCP/agentes la ayuda oficial exige suscripcion de pago activa.
  - Fuente: https://registry.npmjs.org/@higgsfield/cli/latest
- **[confirmed]** Herramienta: PixelLab MCP, 'claude mcp add pixellab https://api.pixellab.ai/mcp -t http -H "Authorization: Bearer YOUR_SECRET"', suscripcion 12 a 50 USD/mes.
  - Correccion: El comando aparece literalmente en la pagina oficial pixellab.ai/mcp (auth por token Bearer obtenido al iniciar sesion). Nota: la doc de Claude Code indica que las opciones (--transport, --header, --scope) deben ir ANTES del nombre; forma mas segura: claude mcp add --transport http --header "Authorization: Bearer TOKEN" pixellab https://api.pixellab.ai/mcp. Precios (12 / 24 / 50 USD/mes: Pixel Apprentice / Artisan / Architect) solo confirmados en terceros; la pagina oficial carga los planes por JS. Solo relevante si se elige pixel art.
  - Fuente: https://www.pixellab.ai/mcp
- **[confirmed]** Herramientas winget: Gyan.FFmpeg, Inkscape.Inkscape, Audacity.Audacity, BlenderFoundation.Blender son ids validos.
  - Correccion: Los cuatro ids existen en microsoft/winget-pkgs: manifests/g/Gyan/FFmpeg (ultima carpeta vista 9.0.2; hay variantes Gyan.FFmpeg.Essentials y Gyan.FFmpeg.Shared), manifests/i/Inkscape/Inkscape (1.4.4), manifests/a/Audacity/Audacity (4.0.1.x), manifests/b/BlenderFoundation/Blender (5.2.2; existe tambien rama LTS). Comando: winget install -e --id <ID>. Blender es innecesario para un juego 2D de stickmen (omitirlo ahorra ~1 GB). Los numeros de version los leyo un modelo resumidor: verificar con 'winget show <ID>'.
  - Fuente: https://github.com/microsoft/winget-pkgs/tree/master/manifests/g/Gyan/FFmpeg
- **[confirmed]** Herramientas: ChipTone (gratis, sonidos CC0), Xelu Controller Prompts (CC0, 2021), Sonniss GameAudioGDC 2015-2024 (gratis, sin regalias ni atribucion, prohibido entrenar IA).
  - Correccion: ChipTone: 'All sounds created using ChipTone are FREE to use for any purpose, commercial or otherwise, under the CC0 licence'; version web HTML5 y escritorio 0.5.1 Windows/macOS. Xelu: 'public domain license under Creative Commons 0 (CC0)', ultima actualizacion 2021 (redundante con Kenney Input Prompts; elegir uno). Sonniss: bundles 2015-2024, 'No attribution is required', 'completely royalty-free for any commercial work', 'Use for AI/ML training is strictly prohibited'; cada ano viene en 5-14 partes ZIP (tamano no indicado en la pagina; son decenas de GB, descargar solo un ano y filtrar).
  - Fuente: https://sonniss.com/gameaudiogdc
- **[confirmed]** Resumen: Suno solo con plan de pago y con limite de descargas (ToS vigente desde 2026-09-03); Udio desactivo descargas tras su acuerdo con UMG; incompetech es CC BY 4.0.
  - Correccion: Suno (blog oficial): desde 2026-09-03 Free = hasta 7 descargas de prueba de por vida, sin derechos comerciales; Pro = 20 descargas/mes; Premier = 60/mes; Studio sin limite; 'Songs downloaded from Suno on paid plans remain yours to use commercially'. Udio: descargas deshabilitadas desde finales de 2025 tras acuerdos con UMG/Warner, sin fecha de regreso (fuentes de prensa, no oficial). Incompetech FAQ: CC BY 4.0, credito obligatorio con el formato 'Titulo Kevin MacLeod (incompetech.com) Licensed under Creative Commons: By Attribution 4.0' en una pantalla de creditos accesible.
  - Fuente: https://suno.com/blog/suno-updates-tos
- **[confirmed]** Resumen: Godot 4.7.2-stable existe; docs 4.7 recomiendan compresion Lossless para 2D, evitar VRAM Compressed, mipmaps solo si la camara aleja; WAV para SFX cortos y Ogg Vorbis para musica.
  - Correccion: Godot 4.7.2-stable publicado el 2026-08-18 (4.7-stable 2026-06-18) segun el archivo de descargas. Importing images (4.7): Lossless es el modo por defecto para 2D; 'VRAM compression should be avoided for 2D'; mipmaps en 2D solo si el proyecto se beneficia visiblemente (camara que aleja), +33% de memoria. Importing audio samples (4.7): WAV para efectos cortos y repetitivos, Ogg Vorbis para musica/voz/efectos largos; modos de compresion WAV: PCM, IMA ADPCM y QOA (QOA es el valor por defecto).
  - Fuente: https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_audio_samples.html
- **[uncertain]** Resumen legal: las mecanicas no tienen copyright pero si el look-and-feel (Tetris v. Xio); no se encontro registro de marca 'STICK FIGHT' de Landfall.
  - Correccion: Tetris Holding, LLC v. Xio Interactive, Inc., 863 F.Supp.2d 394 (D.N.J. 2012) existe y sostiene eso (reglas/mecanicas no protegibles; expresion visual concreta y trade dress si). Es jurisprudencia de un tribunal de distrito de EE. UU., no vinculante fuera; sirve como orientacion, no como garantia. Sobre marcas: no pude comprobar en USPTO/EUIPO/WIPO si 'STICK FIGHT' esta registrada por Landfall ni si existe politica de fan content; sigue sin confirmar. 'Super Smash Bros.' si es marca de Nintendo: no usar 'Smash' en nombre, logo ni marketing comparativo. Requiere busqueda manual del usuario en tmsearch.uspto.gov y euipo.europa.eu/eSearch antes de fijar el nombre.
  - Fuente: https://en.wikipedia.org/wiki/Tetris_Holding,_LLC_v._Xio_Interactive,_Inc.

### Huecos detectados

- Godot 4.7 cambia la via de instalacion de addons: el editor integra la nueva Godot Asset Store (store.godotengine.org, anunciada 2026-05-22); la Asset Library antigua (godotengine.org/asset-library) esta deprecada, pasara a solo lectura y sus assets no se migraron. El investigador sigue hablando de 'AssetLib del editor'. Todo addon citado debe comprobarse en la nueva tienda o instalarse por git/ZIP. Fuente: https://godotengine.org/article/introducing-the-godot-asset-store/
- El MCP alojado de ElevenLabs no genera efectos de sonido (solo agentes + TTS). Falta definir la via real para SFX con IA: web manual o API REST con API key, y verificar en los terminos que plan da licencia comercial y WAV 48 kHz. Fuente: https://elevenlabs.io/docs/agents-platform/operate/hosted-mcp
- Higgsfield: el investigador dejo como duda el requisito de pago, pero la ayuda oficial lo afirma (suscripcion de pago activa obligatoria para MCP; todo consume creditos; 'Unlimited' no aplica por MCP/CLI). Falta ademas: derechos comerciales de las salidas segun plan y segun modelo subyacente (Nano Banana, GPT Image, Kling, Veo), coste en creditos por imagen/video, y precio oficial (higgsfield.ai/pricing no legible sin navegador). Pedir al usuario que confirme su plan y saldo. Fuente: https://higgsfield.ai/creator-hub/help-center/integrations/how-do-i-connect-higgsfield-to-ai-agent
- jsfxr en Windows: el CLI sfxr-to-wav no acepta presets, solo cadenas base58 de sfxr.me, y su entrada por stdin usa /dev/stdin (no existe en Windows nativo). Salida 8 bits/44.1 kHz. Falta un flujo concreto: script Node propio con la API de la libreria, semillas/parametros versionados en el repo y post-proceso con FFmpeg (normalizar, recortar silencios). Tambien falta valorar si el sonido 8-bit encaja con un estilo no retro.
- Efectos secundarios de HDR 2D no tratados: render 2D en espacio lineal (uniforms de shader con hint source_color, alpha blending distinto, fuentes mas gruesas), coste de rendimiento, UI en CanvasLayer para excluirla del glow, y que el glow tambien funciona sin HDR 2D bajando el HDR Threshold. Falta fijar valores concretos de Environment (glow intensity/strength/bloom/blend mode/hdr_threshold) y la regla de color (modulate > 1.0 para lo que brilla).
- Antialiasing de las lineas del stickman: no se menciona Line2D.antialiased ni el ajuste de proyecto de MSAA 2D (rendering/anti_aliasing/quality/msaa_2d), ni grosor de linea/joint mode/cap mode (round) a 1080p, ni como escalan con stretch canvas_items. Es el nucleo del arte del juego y quedo sin especificar ni verificar para 4.7.
- Importacion de SVG en Godot: no se explica que los SVG se rasterizan al importar (parametro de escala en el importador), que no son vectoriales en runtime, ni que subconjunto de SVG soporta el importador (sin texto, filtros limitados). Afecta a la propuesta de armas/iconos en SVG de Recraft o escritos a mano, y al uso de los SVG de Kenney Input Prompts.
- Tipografias: no hay ninguna fuente propuesta ni su licencia. Las fuentes OFL (Google Fonts) exigen incluir el texto de la OFL; hay que elegir fuente para HUD de dano en %, menus y logo, y verificar licencia de uso en logotipo/capsula.
- Registro de procedencia de assets: falta proponer un manifiesto (por ejemplo CREDITS.md / licenses/ con origen, URL, licencia, fecha, herramienta y prompt para lo generado por IA). Es necesario para cumplir CC BY (incompetech), el Content Survey de Steam y la pantalla de licencias de Godot (incluyendo avisos de terceros del motor via COPYRIGHT.txt o Engine.get_copyright_info()).
- Protegibilidad del arte generado por IA: no se aborda que el material generado puramente por IA puede no ser registrable como copyright (criterio de la US Copyright Office), lo que debilita la proteccion del key art/logo propio. Tampoco se revisan los terminos de salida de Recraft de pago, PixelLab ni Higgsfield. No verificado en esta sesion.
- Marcas y nombre: no se hizo la busqueda en USPTO, EUIPO ni WIPO Global Brand Database para 'STICK FIGHT' ni para el nombre propio que se elija; tampoco comprobacion de colision de nombre en Steam/itch.io. Requiere accion manual del usuario. Falta tambien la advertencia de que Tetris v. Xio es un precedente de distrito de EE. UU. y de que conviene diferenciar HUD, siluetas, paleta, sonidos y niveles respecto de Stick Fight y de Smash (no replicar el medidor de % ni la pantalla de resultados con la misma estetica).
- Requisitos de publicacion no cubiertos: especificaciones de assets graficos de Steam (tamanos de capsulas, hero, logo, icono; reglas de contenido de capsulas), tarifa de Steam Direct, cuestionario de contenido maduro por violencia/sangre (el juego tiene sangre con GPUParticles2D) y clasificaciones por edad. Tampoco alternativa itch.io. Sin verificar en esta sesion.
- Arquitectura de audio en Godot sin detallar: layout de buses (Master/Music/SFX/UI), AudioStreamPlayer vs AudioStreamPlayer2D, AudioStreamRandomizer para variar pitch/volumen de golpes repetidos, max_polyphony, modo de loop en importacion de WAV/Ogg, compresion QOA por defecto en WAV (4.7) y objetivos de loudness. Falta tambien decidir musica (ninguna pista concreta elegida; solo fuentes).
- Legibilidad y accesibilidad de los colores de jugador: el diseno asocia habilidad a color; falta una paleta de 4 colores distinguible para daltonismo, con refuerzo por forma/icono, y su comportamiento con glow/HDR 2D (colores saturados que se queman a blanco).
- Precios sin fuente primaria: Recraft Basic (12 USD/mes), PixelLab (12/24/50 USD/mes), Higgsfield (~19 USD/mes) y el umbral de plan de ElevenLabs para WAV 48 kHz/loops solo se apoyan en terceros o no se confirmaron; las paginas oficiales cargan precios por JS. Verificar en navegador antes de comprometer presupuesto. Recraft ademas retiro del plan Free la cifra explicita de creditos diarios (segun terceros).
- Sobredimension de herramientas: Blender, PixelLab, Xelu (duplicado de Kenney Input Prompts) y Sonniss (decenas de GB) probablemente no hacen falta para el MVP; el resumen no prioriza que instalar en la fase 1 frente a lo opcional.

