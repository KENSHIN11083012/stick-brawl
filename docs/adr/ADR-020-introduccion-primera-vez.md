# ADR-020. La introducción completa sale solo la primera vez; la historia se repite en el mural de la sala

- **Fecha:** introducción de la primera vez desde la sub-fase L1 (2026-10-19, `b9f5cc8`); decisión de no cambiarla
  para el parcial final, 2026-12-04
- **Estado:** Aceptada por el equipo; su aceptación frente a la guía queda a criterio del docente

## Contexto

La introducción muda (`IntroOverlay`, 16 s de escena) presenta el conflicto: cae la corona y los cuatro clanes se
la disputan con sus habilidades. Sale la primera vez que se abre el juego en un PC (`progress/intro_seen` en
`user://settings.cfg`) y se puede saltar con cualquier tecla. La revisión del parcial anterior señaló que «la
introducción solo aparece la primera vez» (hallazgo G1-02), y la guía del parcial final pide que la historia se vea
cada vez que se inicia una partida nueva (Tabla 3).

## Decisión

- La introducción completa sigue saliendo solo la primera vez.
- La historia se ve en cada vuelta a la sala, que es la pantalla de inicio: el mural `CrownLoop` repite la misma
  escena en pequeño y en bucle (9 s) en la pared de la sala local. También la cuentan la ceremonia de la corona de
  cada partida con ganador (`CrownCeremony`), el viaje de la corona en el fondo de cada tema (`ThemeStory`) y el
  final oculto (`EndingOverlay`).
- El juego no se modifica para el parcial final.

## Consecuencias

- Las partidas, que duran pocos minutos y se encadenan (ADR-017), no se retrasan con 16 s de escena cada vez.
- Si la evaluación considera que el elemento Historia de la Tabla 3 no se cumple, la guía prevé 0,0 en build y
  sustentación (sección 17.4); el riesgo queda declarado en la desviación D-02.
- Para ver la introducción otra vez basta con poner `intro_seen = 0` en la sección `[progress]` del archivo.

## Alternativas descartadas

- Mostrar la introducción al empezar cada partida nueva, con la opción de saltarla (cambiaba el juego para el parcial
  final, y el equipo decidió no tocarlo).
