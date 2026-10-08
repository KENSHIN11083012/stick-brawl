@echo off
rem Crea una partida en una ventana y va directo a su lobby (sin pasar por el menu). Por defecto solo
rem escucha en esta maquina (127.0.0.1, sin aviso del Firewall): los demas entran con join.cmd desde
rem este mismo PC.
rem Para que entre otro PC:   host.cmd --bind=*      (Windows preguntara por el Firewall)
rem Sin esperar en el lobby:  host.cmd --quick       (tu teclado entra solo y la partida empieza en
rem                                                   cuanto entra otro jugador; --quick=3 espera a 3)
rem Otros argumentos pasan tal cual:   host.cmd --port=24565 --net-sim=50,10,3
start "" "%~dp0.tools\godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." -- --host %*
