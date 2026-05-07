@echo off
setlocal enableextensions enabledelayedexpansion

cd /d "%~dp0"

echo.
echo =============================================================
echo  Initialize git repo for youtube-converter
echo =============================================================
echo.

REM ─── Check git is installed ─────────────────────────────────────────
where git >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: 'git' was not found on PATH.
    echo Install Git for Windows from https://git-scm.com/download/win
    echo During install, accept the default options. Then re-run init-git.bat.
    echo.
    pause
    exit /b 1
)
git --version
echo.

REM ─── Wipe any half-formed .git folder ───────────────────────────────
if exist ".git" (
    echo Found an existing .git folder -- removing it for a clean init...
    rmdir /s /q ".git" 2>nul
    if exist ".git" (
        echo   First removal didn't fully succeed -- trying takeown...
        takeown /F ".git" /R /D Y >nul 2>nul
        icacls ".git" /grant "%USERNAME%":F /T >nul 2>nul
        rmdir /s /q ".git" 2>nul
    )
    if exist ".git" (
        echo.
        echo ERROR: Could not remove .git -- close any tool that has it open
        echo and re-run init-git.bat. As a last resort, delete the .git folder
        echo manually from File Explorer ^(turn on "show hidden files" first^).
        echo.
        pause
        exit /b 1
    )
    echo   .git removed.
)

REM ─── Init repo ──────────────────────────────────────────────────────
echo.
echo Initializing repo on branch 'main'...
git init -b main
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: git init failed. See above.
    pause
    exit /b 1
)

REM ─── Configure author if not already set globally ──────────────────
git config user.email >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo No global git author configured. Setting a placeholder for this repo.
    echo You can change it later with:  git config user.email "you@example.com"
    echo                                git config user.name  "Your Name"
    git config user.email "josh@lovingcarevet.net"
    git config user.name  "Josh"
)

REM ─── Stage and commit ───────────────────────────────────────────────
echo.
echo Staging files (respecting .gitignore)...
git add -A

echo.
echo Files that will be committed:
git status --short

echo.
echo Creating initial commit...
git commit -m "Initial commit: YouTube Transcript Converter"
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo ERROR: git commit failed. See above.
    pause
    exit /b 1
)

echo.
echo =============================================================
echo  SUCCESS -- repo initialized and initial commit created.
echo =============================================================
echo.
echo Tracked files:
git ls-files
echo.
echo Next steps (optional, when you want to push to GitHub):
echo   1. Create an empty repo on GitHub (no README, no .gitignore).
echo   2. git remote add origin https://github.com/YOU/youtube-converter.git
echo   3. git push -u origin main
echo.
pause
endlocal
