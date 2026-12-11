@echo off
title PortuguêsApp - Servidor Local
echo Iniciando PortuguêsApp en http://localhost:3001/ ...
start "" "http://localhost:3001/"
powershell.exe -ExecutionPolicy Bypass -File "%~dp0server.ps1"
pause
