@echo off
title n8n (local)
echo ==========================================
echo   Starting n8n...
echo   Open in browser: http://localhost:5678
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

REM Volume that keeps workflows and credentials (created only once)
docker volume create n8n_data >nul

REM Open the browser after 20 seconds
start "" cmd /c "timeout /t 20 >nul & start http://localhost:5678"

REM Run n8n
docker run -it --rm --name n8n -p 5678:5678 -e GENERIC_TIMEZONE=Asia/Karachi -e TZ=Asia/Karachi -v n8n_data:/home/node/.n8n docker.n8n.io/n8nio/n8n

pause
