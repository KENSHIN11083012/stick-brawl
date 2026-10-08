@echo off
rem Lanza el juego en una ventana. Abre dentro de la sala de entrada: moverse o pulsar un boton es
rem entrar, y con 2 jugadores o mas la partida empieza al eliminar a un amigo. Esc: menu.
rem   play.cmd                  la sala de entrada
rem   play.cmd --quick          sin sala: partida local con tu teclado, para probar rapido
rem   play.cmd --classic-menu   el menu y el lobby de paneles de antes
rem Los argumentos pasan tal cual al juego.
start "" "%~dp0.tools\godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." -- %*
