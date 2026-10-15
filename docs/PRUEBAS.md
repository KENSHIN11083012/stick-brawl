# Pruebas a mano de Erick (lista viva)

Lo que Erick va encontrando al jugar la build. Se apunta aquí tal cual llega y se trabaja después, por tandas.
Cada entrada: fecha, qué vio, causa probable (si se sabe) y estado.

| # | Fecha | Qué vio Erick | Causa probable | Estado |
|---|---|---|---|---|
| 1 | 2026-10-15 | Arriba sale siempre el texto de ayuda (mover, saltar, apuntar...). | La opción "Ayuda en pantalla" viene activada por defecto. | Resuelto por Erick desde Opciones; no quiere cambiar el valor por defecto por ahora. |
| 2 | 2026-10-15 | La escopeta empuja al que dispara pero no empuja a quien le da. | Cada perdigón es un golpe propio de 3 % con empuje calculado sobre esos 3 % (`data/weapons/shotgun.tres`: `damage 3`, `base_knockback 14`, `knockback_growth 24`, 6 perdigones), así que el rival solo se sacude. Ya estaba como decisión abierta: sumar los perdigones que dan en un solo golpe (18 % y su empuje) o subir el empuje por perdigón. Mirar también la escopeta militar. | Pendiente |

Contexto de la primera prueba: dos PCs distintos, la build `stick-brawl-win64.zip` del 2026-10-15.
