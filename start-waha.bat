@echo off
title WAHA (WhatsApp API)

REM ==== Set your own values before running ====
set WAHA_KEY=YOUR_API_KEY
set WAHA_PASSWORD=YOUR_PASSWORD
REM ============================================

echo ==========================================
echo   Starting WAHA (WhatsApp HTTP API)...
echo   Dashboard: http://localhost:3000/dashboard
echo   Login: admin / your WAHA_PASSWORD
echo   (Close this window or press Ctrl+C to stop)
echo ==========================================

REM Check that Docker is running
docker info >nul 2>&1
if errorlevel 1 (
    echo.
    echo [ERROR] Docker is not running. Open Docker Desktop,
    echo wait for "Engine running", then run this file again.
    pause
    exit /b
)

REM Volume that keeps the WhatsApp login (scan the QR only once)
docker volume create waha_sessions >nul

REM Open the dashboard after 25 seconds
start "" cmd /c "timeout /t 25 >nul & start http://localhost:3000/dashboard"

REM Run WAHA
docker run -it --rm --name waha -p 3000:3000 -v waha_sessions:/app/.sessions -e WAHA_API_KEY=%WAHA_KEY% -e WAHA_DASHBOARD_USERNAME=admin -e WAHA_DASHBOARD_PASSWORD=%WAHA_PASSWORD% devlikeapro/waha

pause
