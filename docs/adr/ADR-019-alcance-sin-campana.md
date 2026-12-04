# ADR-019. La versión 2.0.0 conserva la rotación de niveles y no añade campaña, progreso ni récords

- **Fecha:** 2026-12-04 (parcial final, iteración I6)
- **Estado:** Aceptada por el equipo; su aceptación frente a la guía queda a criterio del docente

## Contexto

La guía del parcial final añade requisitos de un juego de un jugador que avanza por niveles: tres niveles con
progresión por desbloqueo y dificultad creciente, botón `Continuar`, progreso guardado y una tabla local de mejores
puntuaciones (Tabla 4). Super Stick Brawl es un juego de lucha para 2 a 4 jugadores en el mismo PC o en red: cada
partida es una ronda en un nivel que el anfitrión elige en la sala (fijo, por tema, en orden o al azar), las partidas
se encadenan (ADR-017) y el resultado es ganar o perder la ronda. El juego tiene 60 niveles en 8 temas, cada tema con
sus trampas y mecánicas, y un final oculto tras 10 victorias.

## Decisión

- No se construye una campaña ni un modo de un jugador para el parcial final. Se conserva la rotación de niveles de
  la versión 1.0.0 (RF-03, RF-32, RF-57).
- No se añaden el botón `Continuar`, el guardado del progreso de niveles ni la tabla de puntuaciones.
- `user://settings.cfg` sigue guardando los ajustes, la introducción vista y las victorias del final oculto (RF-43).
- Cada requisito no cumplido se declara en la sección 1.9 del documento con su causa y su propuesta (D-03 a D-06), y
  se lista como *Won't* en 3.2.3. No se documenta como existente nada que el build no tenga.

## Consecuencias

- El juego que se entrega es el que se diseñó, se probó (2067 pruebas GUT) y se documentó.
- La evaluación de la Tabla 4 puede bajar en el criterio B1; el riesgo está registrado (R-16).
- La tabla de puntuaciones y un recorrido por los mapas de Jefes en orden quedan como trabajo futuro (7.5).

## Alternativas descartadas

- Añadir una campaña sobre los cuatro mapas de Jefes, con desbloqueo, puntaje y récords guardados: era un modo de
  juego nuevo con su red, sus pruebas y su documentación, y el equipo prefirió no entregarlo sin probar.
- Presentar la rotación como si fuera una progresión por desbloqueo (sería una afirmación falsa).
