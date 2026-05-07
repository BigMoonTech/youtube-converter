@echo off
setlocal enableextensions enabledelayedexpansion

cd /d "%~dp0"

echo.
echo =============================================================
echo  YouTube Transcript Converter -- Server
echo =============================================================
echo.

if not exist ".venv\Scripts\python.exe" (
    echo  ERROR: .venv not found at "%CD%\.venv".
    echo  Run setup.bat first.
    echo.
    pause
    exit /b 1
)

echo Activating .venv ...
call ".venv\Scripts\activate.bat"
if !ERRORLEVEL! NEQ 0 (
    echo.
    echo  ERROR: Could not activate .venv\Scripts\activate.bat.
    echo.
    pause
    exit /b 1
)

REM Pick the port (default 8000). To change, run:  run.bat 8765
set "PORT=%~1"
if "%PORT%"=="" set "PORT=8000"

echo.
echo Starting server at  http://127.0.0.1:%PORT%
echo Press Ctrl+C in this window to stop.
echo.
echo If the server crashes, the error will stay on screen and you
echo can scroll up to read it. Close this window with the X to dismiss.
echo.

REM Open the browser tab a couple seconds after we start (won't block).
start "" /b cmd /c "timeout /t 2 /nobreak >nul && start http://127.0.0.1:%PORT%"

REM Run uvicorn in the foreground.
python -m uvicorn app:app --host 127.0.0.1 --port %PORT%
set "EXITCODE=!ERRORLEVEL!"

echo.
echo =============================================================
if "!EXITCODE!"=="0" (
    echo  Server stopped cleanly.
) else (
    echo  Server exited with code !EXITCODE!.
    echo  Scroll up to see any error or stack trace.
)
echo =============================================================
echo.
pause
endlocal
