# Decisiones

Registro numerado. Una decisión cerrada no se reabre sin que Erick lo pida.

## Cerradas por Erick (2026-10-07)

| # | Decisión |
|---|---|
| C1 | Combate tipo Smash sobre ragdoll: daño en %, knockback creciente, 3 vidas, muerte al salir de pantalla |
| C2 | Online desde el inicio (entra en la Fase 2) |
| C3 | Solo PC Windows |
| C4 | Juego 2D; stickmen dibujados por código |
| C5 | Carpeta `C:\Users\erick\Documents\stick-brawl`; una sola rama `main` |
| C6 | Una habilidad única con cooldown por color de stickman; armas que caen del cielo |

## Valores por defecto (se aplican mientras Erick no diga otra cosa)

| # | Tema | Valor |
|---|---|---|
| D1 | Motor de físicas 2D | Lo decide la regla de la sub-fase 1e; Godot Physics gana si pasa todas las pruebas obligatorias |
| D2 | Colisión sólida entre cuerpos de jugadores distintos | No en v1; el contacto es solo por golpes |
| D3 | Ataques sin arma | Jab + golpe fuerte cargado |
| D4 | Recuperación | 1 salto aéreo, control aéreo al 60 % |
| D5 | Apuntado | Mando: stick derecho. Teclado: última dirección de movimiento. Sin ratón |
| D6 | Hit-stop | Visual y por personaje; cámara lenta solo en el KO final |
| D7 | Jugadores | Hasta 4 online; se pueden mezclar varios locales por PC |
| D8 | Unión a mitad de partida | No |
| D9 | Tiempo agotado | Gana quien tenga más vidas, luego menor %, luego empate |
| D10 | Desconexión de un cliente | Sus jugadores quedan eliminados; con 1 vivo termina la ronda |
| D11 | Pausa | Solo offline; en online no hay pausa |
| D12 | Puerto | 24565/UDP; pruebas automáticas ligadas a 127.0.0.1 |
| D13 | Repositorio | Solo local, sin remoto |
| D14 | Capturas con ventana | 1280×720, pocos segundos, solo al cerrar una sub-fase con cambio visible |
| D15 | Sin mandos disponibles | Soporte de mando probado con eventos sintéticos; prueba real aplazada |
| D16 | Sin segunda persona en el hito H3 | Se pasa con clumsy y 2 jugadores en un teclado; la prueba online real queda pendiente |
| D17 | Idioma de la interfaz | Español |
| D18 | Teclado | KB1 = WASD + F/G/H; KB2 = flechas + numérico 1/2/3 |
| D19 | Sustitutos | Blink → impulso aéreo si falla el teletransporte en 1e; plataformas atravesables fuera de v1 si fallan en 1e |

## Registro de decisiones técnicas (ADR)

Todavía ninguna. Previstas: ADR-001 detección de errores de Godot por CLI (0c), ADR-002 motor de físicas (1e).
