@echo off
rem Hostea una partida de prueba en una ventana. Por defecto solo escucha en esta maquina
rem (127.0.0.1, sin aviso del Firewall): los demas entran con join.cmd desde este mismo PC.
rem Para que entre otro PC:   host.cmd --bind=*      (Windows preguntara por el Firewall)
rem Otros argumentos pasan tal cual:   host.cmd --port=24565 --net-sim=50,10,3
start "" "%~dp0.tools\godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." -- --host %*
