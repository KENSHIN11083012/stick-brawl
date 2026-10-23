# ADR-005. Ajustes obligatorios de ENet y de la red de Godot

- **Fecha:** 2026-10-07 (sub-fase 2e1)
- **Estado:** Aceptada

## Contexto

Con los valores por defecto, tres comportamientos de ENet y de la red de Godot rompían la sincronización de los
ragdolls. Se midieron con sondas en el escenario `net_sync`:

1. Al crear el servidor ENet con número de canales, en Godot 4.7.2 el servidor anuncia un ancho de banda de entrada de
   pocos bytes por segundo, y cada cliente, durante el segundo siguiente a conectarse, limita sus paquetes no fiables a
   1 de cada 32. El anfitrión recibía 121 de 152 snapshots y el títere se quedaba congelado 104 frames.
2. El limitador de paquetes no fiables de ENet descarta paquetes cuando empeora el tiempo de ida y vuelta, que en
   localhost oscila entre 0 y 8 ms con cada frame.
3. Con el reenvío automático de Godot (`server_relay`), si dos clientes se van en el mismo instante, el anfitrión
   intenta avisar al segundo de la salida del primero y Godot registra `Unable to send packet on channel 0`.

## Decisión

- El servidor y el cliente ENet se crean sin número de canales.
- El limitador de paquetes no fiables se desactiva en cada conexión (`throttle_configure(5000, 32, 0)`).
- `SceneMultiplayer.server_relay = false`, y `NetManager` no envía a peers cuya conexión ya está cerrada
  (`Transport.is_peer_connected`).

Los tres ajustes están en `src/net/transports/enet_transport.gd` y `src/autoload/net_manager.gd`.

## Consecuencias

- Un cliente solo conoce al anfitrión (peer 1); todo lo demás lo reenvía el juego, como ya decía el diseño.
- Ninguno de los tres ajustes se cambia sin repetir `net_sync/basic` y `net_sync/three` varias veces seguidas.

## Alternativas descartadas

- Dejar los valores por defecto de ENet y el reenvío automático de Godot.
