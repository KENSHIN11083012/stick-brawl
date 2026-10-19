# Super Stick Brawl en itch.io

Cómo se publica el juego (sub-fase 11d, ADR-009) y el texto de la página, listo para copiar. La página la crea y la
gestiona Erick; las builds se suben con `tools\publish_itch.ps1`.

## Subir una build

1. `tools\export.ps1` (y `tools\smoke_build.ps1`) sobre `main` sin cambios sin commit.
2. Una sola vez en cada PC: `.tools\butler\butler.exe login` (lo hace Erick: abre el navegador para autorizar
   butler con su cuenta de itch.io).
3. `tools\publish_itch.ps1 -Target <usuario>/super-stick-brawl -DryRun` para ver qué subiría, y sin `-DryRun`
   para subir. La build va al canal `windows` con la versión `config/version` + el commit (p. ej. `0.1.0+a4be7e9`).
   butler solo sube lo que cambia de una build a otra.

## Antes de hacer la página pública

- [ ] Nombre comprobado en los registros de marcas (USPTO y EUIPO): "Super … Brawl" recuerda a *Super Smash Bros.
      Brawl* (ver `docs/STATUS.md`, sub-fase 11a).
- [ ] Política de privacidad publicada (Epic la pide para un juego con EOS): borrador en `docs/PRIVACIDAD.md`,
      revisado por Erick.
- [ ] En el Epic Developer Portal: un sandbox de desarrollo aparte del **Live** (hoy el juego usa el Live) y revisar
      las pautas de Epic para juegos con EOS.
- [ ] Saber que las credenciales de cliente de EOS van dentro del juego y se pueden extraer (ADR-008): para un
      juego gratis entre amigos se acepta.
- [ ] Probar la build descargada desde itch.io en un PC que no sea el de desarrollo.

## Texto de la página

**Título:** Super Stick Brawl

**Frase corta:** Peleas de muñecos de palo con física, armas y hasta 4 jugadores, en el mismo PC o por internet.

**Descripción:**

Super Stick Brawl es un juego de lucha de plataformas para 2 a 4 jugadores. Los luchadores son muñecos de palo con
física de verdad: tropiezan, salen volando y se agarran como pueden. Cada golpe sube el % de daño del rival y, cuanto
más alto, más lejos sale: échalo del escenario para quitarle una vida.

- Golpes apuntados: toque para un golpe rápido, mantén y suelta para uno fuerte, y escudo para bloquear.
- 19 armas que caen durante la partida: pistolas, fusiles, escopetas, lanzacohetes, espada, lanza y más.
- Una habilidad por color de jugador.
- 56 mapas por temas, con trampas (pinchos, lava, sierras, láseres, cajas rompibles) y mecánicas (plataformas que
  se mueven o giran, cintas, plataformas fantasma, paredes que aplastan, pilares que se hunden, péndulos).
- En el mismo PC con teclado y mandos, en tu red local (búsqueda automática o por IP) o **por internet con un código
  de 6 letras** (servicios de Epic Online Services; no hace falta cuenta de Epic).

Proyecto de aula de la asignatura Teoría de Decisiones: el juego aplica sus métodos (panel F2 en la partida).

**Controles básicos** (la tabla completa está en el juego: Opciones > Controles):

| Acción | Teclado 1 (con ratón) | Teclado 2 | Mando |
|---|---|---|---|
| Moverse | A / D | flechas | stick izquierdo |
| Apuntar | ratón | dirección de movimiento | stick derecho |
| Saltar | W o Espacio | flecha arriba o Ctrl | A |
| Atacar (toque: rápido; mantener y soltar: fuerte) | clic izquierdo | C | X |
| Escudo | clic derecho | V | B |
| Lanzar el arma | F | B | RB |
| Habilidad | Q | N | Y |

**Requisitos:** Windows 10 u 11 de 64 bits y una tarjeta gráfica con DirectX 12. Para jugar por internet, conexión a
internet; el juego pide permiso al Firewall de Windows la primera vez (marca redes privadas y públicas).

**Créditos:** hecho con Godot Engine (MIT), Godot Rapier Physics 2D (MIT) y EOSG (MIT) con el EOS SDK de Epic Games.
Todo el arte y los sonidos los genera el juego por código. Detalle en `CREDITS.md` (va dentro del zip).

**Ajustes de la página recomendados:** tipo *Downloadable*; *Kind of project* "Game"; precio gratis o "No payments"
(o "paga lo que quieras" si Erick lo decide); plataforma Windows en el archivo subido (butler la marca sola por el
canal `windows`); visibilidad **Draft** hasta completar la lista de arriba.
