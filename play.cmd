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
if not exist "%game%\.godot\global_script_class_cache.cfg" (
    start "" /wait "%engine%" --headless --path "%game%" --import
    if errorlevel 1 exit /b 1
)
start "" "%engine%" --path "%game%"
