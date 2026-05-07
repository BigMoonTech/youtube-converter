@echo off
setlocal enableextensions

echo.
echo =============================================================
echo  Stopping any uvicorn / python servers from this app
echo =============================================================
echo.

echo [1] Killing python.exe processes whose command line contains "uvicorn"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$pids = (Get-CimInstance Win32_Process -Filter \"Name='python.exe'\" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*uvicorn*' }).ProcessId; if ($pids) { foreach ($id in $pids) { Write-Host ('   Killing PID ' + $id); Stop-Process -Id $id -Force -ErrorAction SilentlyContinue } } else { Write-Host '   (no uvicorn-running python found)' }"

echo.
echo [2] Killing whatever is listening on common app ports (8000, 8765)
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ports = 8000, 8765; foreach ($port in $ports) { $conns = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue; if ($conns) { foreach ($c in $conns) { Write-Host ('   Killing PID ' + $c.OwningProcess + ' (port ' + $port + ')'); Stop-Process -Id $c.OwningProcess -Force -ErrorAction SilentlyContinue } } else { Write-Host ('   (nothing listening on ' + $port + ')') } }"

echo.
echo =============================================================
echo  Done. Run status.bat to confirm.
echo =============================================================
echo.
echo Press any key to close this window...
pause >nul
endlocal
