# ADR-006. Las caídas bruscas las detecta el juego, no solo ENet

- **Fecha:** 2026-10-07 (sub-fase 2f)
- **Estado:** Aceptada

## Contexto

El plan pide que, si un PC se cae sin despedirse, se detecte en 6 s o menos. Solo con el tiempo de espera de ENet se
midió, matando el proceso con `taskkill` en localhost: el anfitrión pierde a un cliente en 5,76 a 5,90 s, y un cliente
pierde al anfitrión en 5,40 a 5,92 s (4 ejecuciones de cada). Pasa con un 2 a 4 % de margen. ENet reintenta un paquete
fiable doblando la espera y solo corta en uno de esos reintentos, así que, según el ping, el corte puede caer en
cualquier punto entre 3 y más de 6,5 s.

## Decisión

`NetManager` lleva su propia cuenta (`SilenceWatch`, `src/net/silence_watch.gd`): 4000 ms sin recibir nada de un peer
es una caída. En una sesión siempre hay tráfico (un ping cada 0,5 s en cada sentido), así que son ocho pings seguidos
sin llegar. Además, conectar tiene un tope de 8 s (`CONNECT_TIMEOUT_MS`). Los ajustes de ENet no se tocan y quedan de
respaldo.

## Consecuencias

- Medido después: 3,99 a 4,00 s en los dos sentidos (10 ejecuciones), un 33 % por debajo del límite.
- Vale igual para cualquier transporte (ENet o EOS).
- Un proceso que se queda parado más de 4 s en plena partida (carga larga, depurador) pierde la sesión.
- El motivo `host_closed` no distingue "cerró" de "dejó de responder".

## Alternativas descartadas

- Depender solo del tiempo de espera de ENet: margen mínimo y corte imprevisible.
