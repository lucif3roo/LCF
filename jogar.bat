@echo off
rem LCF by Lucif3ro - github.com/lucif3roo/LCF
rem   jogar.bat             joga (na primeira vez: pastas, DLSS, shaders e pipelines)
rem   jogar.bat configurar  menu: resolucao, DLSS, perfil, pastas
rem   jogar.bat preparar    so traduz shaders e compila pipelines
set "ACAO=%~1"
if "%ACAO%"=="" set "ACAO=jogar"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\lcf.ps1" -Acao %ACAO%
pause
