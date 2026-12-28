@echo off
setlocal
set "game=%~dp0."
set "engine=%~dp0runtime\godot-4.5.1\Godot_v4.5.1-stable_win64.exe"
if not exist "%engine%" (
    if not defined GODOT4 (
        echo Please restore Godot 4.5.1 in the runtime folder or set GODOT4 to the path of the engine.
        pause
        exit /b 1
    )
    set "engine=%GODOT4%"
)
rem Check the recordings too when an update is unpacked over a working game.
set "attempt=0"
:verify
if not exist "%game%\.godot\global_script_class_cache.cfg" goto prepare
for /r "%game%\snd" %%a in (*.ogg) do if not exist "%game%\.godot\imported\%%~nxa-*.oggvorbisstr" goto prepare
if /i "%~1"=="--prepare" exit /b 0
start "" "%engine%" --path "%game%"
exit /b %errorlevel%

:prepare
if %attempt% GEQ 3 goto failed
set /a attempt+=1 >nul
echo Preparing game files ^(%attempt%/3^)...
start "" /wait "%engine%" --headless --disable-crash-handler --single-threaded-scene --path "%game%" --import
if errorlevel 1 goto prepare
goto verify

:failed
echo Godot could not finish importing game files. Please check the installation and available disk space.
if /i not "%~1"=="--prepare" pause
exit /b 1
