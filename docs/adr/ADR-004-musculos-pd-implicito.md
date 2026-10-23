# ADR-004. Músculos y límites con PD implícito

- **Fecha:** 2026-10-07 (sub-fase 1d)
- **Estado:** Aceptada

## Contexto

Los músculos del stickman llevan cada hueso hacia su pose. El plan pedía un controlador PD explícito
(`τ = Kp·error − Kd·velocidad`) con ganancias normalizadas por la inercia efectiva `I_eff` (el hueso y todo lo que
cuelga de él), y daba por estable `S = ωn²·dt² + 4·ζ·ωn·dt ≤ 2`.

Medido en `pose_hold` (sin gravedad), el stickman diverge en menos de 1 s: 37 rad/s de giro medio y articulaciones
separadas 380 px. La cuenta de estabilidad suponía que el cuerpo que recibe el torque tiene inercia `I_eff`, pero su
inercia propia es mucho menor (muslo 90,7 frente a 696; pecho 363 frente a 3124): en el aire, la ganancia real del lazo
es hasta 8 veces la calculada.

## Decisión

Mismas ganancias (`Kp = I_eff·ωn²`, `Kd = 2·ζ·I_eff·ωn`), pero el torque se resuelve de forma implícita para un tick,
con la inercia propia del cuerpo (más la del padre si recibe la reacción):

```
g      = (Kd·dt + Kp·dt²) · invI          invI = 1/I_hijo (+ 1/I_padre)
ω_fin  = (ω + Kp·error·dt·invI) / (1 + g)
τ      = (ω_fin − ω) / (dt · invI)
```

El resorte de los límites articulares usa la misma fórmula con amortiguamiento crítico propio, solo fuera del rango.

## Consecuencias

- Es estable con cualquier ganancia (probado con ×1, ×100 y ×10 000). Con ganancias bajas equivale al PD clásico; con
  ganancias altas se convierte en un servo de velocidad con constante de tiempo `2·ζ/ωn` (64 ms a 5 Hz).
- Resultado con 3 semillas y giro inicial aleatorio: error medio de 0,05 rad en el tick 120, velocidad angular media
  de 0,02 rad/s en reposo y separación de articulaciones de 0,42 px.
- `S` se conserva como comprobación de diseño, no como garantía de estabilidad. `docs/TUNING.md` todavía muestra la
  fórmula explícita en un bloque de código: manda este ADR.

## Alternativas descartadas

- PD explícito: diverge.
- Servo puro por velocidad angular: pierde la respuesta de PD cuando el personaje está apoyado.
