@echo off
rem Abre el juego en una ventana y se une a una partida creada con host.cmd: quedas en la sala de
rem entrada del anfitrion (moverse o pulsar un boton es entrar).
rem   join.cmd                               al host de este mismo PC (127.0.0.1)
rem   join.cmd 192.168.1.20                  al host de otro PC
rem   join.cmd --quick                       tu teclado entra solo y se marca listo
rem   join.cmd --net-sim=50,10,3             con mala red simulada: lag ms, jitter ms, perdida en porcentaje
rem   join.cmd 192.168.1.20 --port=24565     los demas argumentos pasan tal cual
setlocal
set "JOIN_IP=127.0.0.1"
set "JOIN_ARGS=%*"
set "JOIN_FIRST=%~1"
if not defined JOIN_FIRST goto launch
rem Si lo primero no empieza por "--", es la IP: se quita de la lista de argumentos.
if "%JOIN_FIRST:~0,2%"=="--" goto launch
set "JOIN_IP=%JOIN_FIRST%"
call set "JOIN_ARGS=%%JOIN_ARGS:*%JOIN_FIRST%=%%"
:launch
start "" "%~dp0.tools\godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." -- --join=%JOIN_IP% %JOIN_ARGS%
endlocal
