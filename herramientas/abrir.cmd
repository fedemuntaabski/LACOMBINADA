@echo off
rem Busca Python y corre una herramienta de esta carpeta. Lo usan los accesos de doble clic.
chcp 65001 >nul
set "PYTHONUTF8=1"
set "BUSCADO="
for %%p in ("python" "py -3") do if not defined BUSCADO (
	%%~p -c "import sys; sys.exit(sys.version_info < (3, 11))" >nul 2>nul && set "BUSCADO=%%~p"
)
if not defined BUSCADO (
	echo Falta Python 3.11 o más nuevo.
	echo Bajalo de https://www.python.org/downloads/ y, al instalarlo, marcá "Add python.exe to PATH".
	pause
	exit /b 1
)
%BUSCADO% "%~dp0%~1"
if errorlevel 1 pause
