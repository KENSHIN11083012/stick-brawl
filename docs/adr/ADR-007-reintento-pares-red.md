# ADR-007. Reintento de pares de red intermitentes en el gate

- **Fecha:** 2026-10-14 (decisión de Erick Ocampo)
- **Estado:** Aceptada

## Contexto

Los pares de red del gate (M2) corren en tiempo real, uno tras otro, y el gate se paraba en el primer fallo. Con unos
130 pares (más de una hora en serie), un par que falla de vez en cuando por una carrera de la propia prueba tira el
gate entero. Si cada par falla por azar con probabilidad p, un gate limpio sale con probabilidad (1 − p)^N: con
N = 130 y p = 1 %, un 27 %. Además, repetir un par sobrescribía sus logs, y así se perdieron los de un fallo.

## Decisión

Solo para M2 (import, lint, formato, GUT y M1 son deterministas y siguen parando en el primer fallo):

1. M2 corre todos los pares y anota los que fallan.
2. Los logs de cada par fallido se guardan en `.out\failures\<fecha-hora>_<escenario>_<caso>\` antes de repetir nada.
3. Al terminar, cada par fallido se repite 5 veces. Si falla alguna, es un fallo real y el gate falla. Si pasan las 5,
   es un intermitente: cuenta como bueno, pero la línea final lo nombra
   (`M2 y/y (intermitentes: escenario/caso 5/5, …)`).
4. Con más de 2 intermitentes en un mismo gate, el gate falla.

## Consecuencias

- No se esconde nada: los intermitentes salen en la línea `Gate:` y en `.out\failures\resumen.txt`.
- Un gate con fallos tarda más (5 repeticiones por par).
- Un fallo real que ocurra 1 de cada 6 veces pasaría las 5 repeticiones el 40 % de las veces; de ahí el nombre en la
  línea final y el tope de 2.
- Los umbrales de las pruebas no se tocan.

## Alternativas descartadas

- Parar en el primer fallo: el gate casi nunca saldría verde.
- Bajar umbrales o quitar pares del gate.
