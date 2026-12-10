@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "bitstream=%~dp0impl\pnr\Memoria_Crono.fs"
if not exist "%bitstream%" goto :extraer
set "programmer="
for %%P in (programmer_cli.exe) do set "programmer=%%~$PATH:P"
for /d %%D in ("%SystemDrive%\Gowin\*" "%ProgramFiles%\Gowin\*") do (
    if not defined programmer if exist "%%~fD\Programmer\bin\programmer_cli.exe" set "programmer=%%~fD\Programmer\bin\programmer_cli.exe"
    if not defined programmer if exist "%%~fD\bin\programmer_cli.exe" set "programmer=%%~fD\bin\programmer_cli.exe"
)
if not defined programmer goto :manual
set "scan=%TEMP%\Memoria_Crono_scan_%RANDOM%_%RANDOM%.txt"
echo Detectando la Tang Primer 25K...
"%programmer%" --scan >"%scan%" 2>&1
if errorlevel 1 goto :revisar
type "%scan%"
findstr /I /R /C:"^ *1 device(s) found" "%scan%" >nul || goto :revisar
findstr /I /L /C:"0x0001281B" /C:"0x1281B" "%scan%" >nul || goto :revisar
del "%scan%" >nul 2>&1
echo Grabando el juego en la Flash de la GW5A-25A desde la direccion cero...
"%programmer%" --device GW5A-25A --run 54 --spiaddr 0x000000 --fsFile "%bitstream%"
if errorlevel 1 goto :fallo
echo Al finalizar la verificacion, desconecta y reconecta la Tang para comprobar el arranque.
pause
exit /b 0

:revisar
echo Revisa la deteccion en GOWIN Programmer y selecciona la Tang. Detalle del escaneo:
type "%scan%"
del "%scan%" >nul 2>&1
goto :manual

:extraer
echo Extrae el ZIP completo antes de ejecutar este archivo.
goto :fallo

:manual
echo Abre GOWIN Programmer. En LEEME.txt se indica como seleccionar la placa y grabar la Flash.
:fallo
pause
exit /b 1
