@echo off
rem Lanza el juego en una ventana y abre el menu principal.
rem   play.cmd            menu: Jugar en este PC, Crear partida, Unirse por IP, Salir
rem   play.cmd --quick    sin menu ni lobby: partida local con tu teclado, para probar rapido
rem Los argumentos pasan tal cual al juego.
start "" "%~dp0.tools\godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." -- %*
