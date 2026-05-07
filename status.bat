@echo off
setlocal enableextensions

echo.
echo =============================================================
echo  Status check -- is anything from this app still running?
echo =============================================================
echo.

echo [1] All python.exe / pythonw.exe processes
tasklist /FI "IMAGENAME eq python.exe" 2>nul | findstr /I "python.exe"
if errorlevel 1 echo   (no python.exe running)
tasklist /FI "IMAGENAME eq pythonw.exe" 2>nul | findstr /I "pythonw.exe"
if errorlevel 1 echo   (no pythonw.exe running)

echo.
echo [2] python processes running uvicorn (PID and command line)
powershell -NoProfile -ExecutionPolicy Bypass -Command "$p = Get-CimInstance Win32_Process -Filter \"Name='python.exe'\" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*uvicorn*' }; if ($p) { $p | Select-Object ProcessId,CommandLine | Format-List } else { '   (no uvicorn-running python found)' }"

echo.
echo [3] Anything listening on common app ports
echo   Port 8000:
netstat -ano | findstr /R /C:"LISTENING" | findstr ":8000 "
if errorlevel 1 echo     (nothing listening on 8000)
echo   Port 8765:
netstat -ano | findstr /R /C:"LISTENING" | findstr ":8765 "
if errorlevel 1 echo     (nothing listening on 8765)

echo.
echo =============================================================
echo  To kill a stuck server, run stop.bat
echo  Or kill a single PID with:  taskkill /F /PID  PID_HERE
echo =============================================================
echo.
echo Press any key to close this window...
pause >nul
endlocal
