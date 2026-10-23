# ADR-008. Epic Online Services con la parte nativa de EOSG

- **Fecha:** 2026-10-18 (sub-fase 11b)
- **Estado:** Aceptada (decisión de Erick Ocampo)

## Contexto

Jugar por internet sin abrir puertos en el router necesita un servicio con salas y relay. Steam cuesta 100 USD; Epic
Online Services (EOS) es gratis (Epic Games, s. f.). Para usarlo desde Godot existe EOSG (Lourenco, s. f.), con
licencia MIT. Su plugin completo registra 10 autoloads (uno llama a EOS en cada frame) y su `eos.gd` (140 KB, sin
tipos) usa el autoload `EOSGRuntime` 218 veces: con el tipado estricto del proyecto no compila.

## Decisión

El juego por internet va por EOS con EOSG 2.3.1, solo con su parte nativa: `eosg.gdextension`, `bin/windows/` (la
librería de EOSG, `EOSSDK-Win64-Shipping.dll` y `xaudio2_9redist.dll`, sin el `.pdb`), `LICENSE.md` y `README.md`.

- `src/net/transports/eos_service.gd` habla con el singleton nativo `IEOS` por su nombre, sin referencias estáticas a
  clases del addon, y le pasa objetos propios y tipados.
- Solo se toca el SDK si alguien llama a `start()` (la caja `INTERNET` de la sala): el juego, las pruebas y el gate
  van igual sin EOS.
- Entrada anónima con el Device ID del PC (EOS Connect): el jugador no necesita cuenta de Epic.
- Credenciales en `data/eos/credentials.cfg`, que no se versiona (plantilla `credentials.example.cfg`) y se exporta
  dentro del build.

## Consecuencias

- El build crece unos 21 MB (la DLL del SDK).
- Las credenciales de cliente van dentro del juego y se pueden extraer; para un juego gratis entre amigos se acepta
  (política Peer2Peer, sin permisos de servidor).
- Al actualizar EOSG hay que revisar los nombres de las propiedades de las opciones en su `eos.gd`.
- Publicar con EOS pide cumplir las pautas de Epic y tener una política de privacidad (`docs/PRIVACIDAD.md`).

## Alternativas descartadas

- Steam: cuesta 100 USD.
- El plugin completo de EOSG: no compila con el tipado estricto y añade 10 autoloads.
- Solo IP y red local: no permite jugar entre redes distintas sin abrir puertos.
