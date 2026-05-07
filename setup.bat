@echo off
setlocal enableextensions enabledelayedexpansion

cd /d "%~dp0"

echo.
echo =============================================================
echo  YouTube Transcript Converter -- Setup
echo =============================================================
echo.
echo Working directory: %CD%
echo.

REM --- Step 1: Locate Python -------------------------------------------------
echo [1/4] Looking for Python...
set "PY="
where py >nul 2>nul
if !ERRORLEVEL! EQU 0 (
    set "PY=py -3"
    echo       Found 'py' launcher.
) else (
    where python >nul 2>nul
    if !ERRORLEVEL! EQU 0 (
        set "PY=python"
        echo       Found 'python' on PATH.
    ) else (
        echo.
        echo  ERROR: Python 3 was not found on PATH.
        echo  Install Python 3.10+ from https://www.python.org/downloads/
        echo  During install, tick "Add Python to PATH", then re-run setup.bat.
        echo.
        pause
        exit /b 1
    )
)

%PY% --version
if !ERRORLEVEL! NEQ 0 (
    echo.
    echo  ERROR: Python launcher exists but failed to run.
    echo.
    pause
    exit /b 1
)
echo.

REM --- Step 2: Make sure we have a clean Windows venv -----------------------
echo [2/4] Preparing virtual environment...
if exist ".venv\Scripts\python.exe" (
    echo       Found an existing Windows .venv -- reusing it.
) else (
    if exist ".venv" (
        echo       Removing stale .venv folder...
        rmdir /s /q ".venv" 2>nul
        if exist ".venv" (
            echo       First removal didn't fully succeed -- trying with takeown...
            takeown /F ".venv" /R /D Y >nul 2>nul
            icacls ".venv" /grant "%USERNAME%":F /T >nul 2>nul
            rmdir /s /q ".venv" 2>nul
            if exist ".venv" (
                echo.
                echo  ERROR: Could not remove the existing .venv folder.
                echo  Close any IDE / terminal that has it open, then re-run setup.bat.
                echo  As a last resort, delete the .venv folder manually.
                echo.
                pause
                exit /b 1
            )
        )
    )
    echo       Creating .venv with %PY% -m venv ...
    %PY% -m venv .venv
    if !ERRORLEVEL! NEQ 0 (
        echo.
        echo  ERROR: Failed to create the virtual environment.
        echo  See the error message above.
        echo.
        pause
        exit /b 1
    )
    echo       .venv created.
)
echo.

REM --- Step 3: Activate venv -----------------------------------------------
echo [3/4] Activating .venv ...
call ".venv\Scripts\activate.bat"
if !ERRORLEVEL! NEQ 0 (
    echo.
    echo  ERROR: Could not activate .venv\Scripts\activate.bat.
    echo.
    pause
    exit /b 1
)
echo       Active. python =
where python
echo.

REM --- Step 4: Install dependencies ----------------------------------------
echo [4/4] Installing dependencies into .venv ...
echo       Upgrading pip...
python -m pip install --upgrade pip
if !ERRORLEVEL! NEQ 0 (
    echo.
    echo  ERROR: Could not upgrade pip. Check the output above.
    echo.
    pause
    exit /b 1
)
echo.
echo       Installing requirements.txt...
python -m pip install -r requirements.txt
if !ERRORLEVEL! NEQ 0 (
    echo.
    echo  ERROR: pip install -r requirements.txt failed.
    echo  Scroll up to see the actual error from pip.
    echo.
    pause
    exit /b 1
)

echo.
echo =============================================================
echo  SUCCESS -- setup complete.
echo  Run "run.bat" to start the server at http://127.0.0.1:8000
echo =============================================================
echo.
pause
endlocal
