# Pruebas a mano de Erick (lista viva)

Lo que Erick va encontrando al jugar la build. Se apunta aquí tal cual llega y se trabaja después, por tandas.
Cada entrada: fecha, qué vio, causa probable (si se sabe) y estado.

| # | Fecha | Qué vio Erick | Causa probable | Estado |
|---|---|---|---|---|
| 1 | 2026-10-15 | Arriba sale siempre el texto de ayuda (mover, saltar, apuntar...). | La opción "Ayuda en pantalla" viene activada por defecto. | Resuelto por Erick desde Opciones; no quiere cambiar el valor por defecto por ahora. |
| 2 | 2026-10-15 | La escopeta empuja al que dispara pero no empuja a quien le da. | Cada perdigón es un golpe propio de 3 % con empuje calculado sobre esos 3 % (`data/weapons/shotgun.tres`: `damage 3`, `base_knockback 14`, `knockback_growth 24`, 6 perdigones), así que el rival solo se sacude. Ya estaba como decisión abierta: sumar los perdigones que dan en un solo golpe (18 % y su empuje) o subir el empuje por perdigón. Mirar también la escopeta militar. | Pendiente |
| 3 | 2026-10-15 | El lanzagranadas: la granada rebota en el escenario, pero al disparar directo a un rival lo atraviesa y sigue de largo; Erick esperaba que impactara en el y explotara. | Esta hecho asi a proposito en la 6d: la granada solo choca con el mundo y explota al acabar la mecha (180 ticks = 1.5 s, lo que pedia el plan); los proyectiles no tienen cuerpo para los jugadores (el cohete si explota al tocar a alguien). Opciones: que explote al tocar a un jugador, o que rebote en el y siga con su mecha. | Pendiente de que Erick elija |
| 4 | 2026-10-15 | Con la espada en la mano, saltando, no consigue atacar. | No esta hecho a proposito: ni el codigo del ataque (`AttackController.update`, `Stickman._update_attack`) ni los datos de la espada impiden atacar en el aire, y el plan dice que se puede. Probable fallo: o el ataque no llega a empezar en el aire con un arma, o empieza pero no se ve ni golpea (la animacion del brazo armado se anula cuando el brazo solo sostiene el arma). Hay que reproducirlo con un escenario (espada, salto, atacar en el apice) antes de arreglarlo; mirar tambien la lanza. | Pendiente: probable error |

Contexto de la primera prueba: dos PCs distintos, la build `stick-brawl-win64.zip` del 2026-10-15.
