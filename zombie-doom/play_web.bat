@echo off
rem DEAD ZONE 웹 빌드를 로컬 서버로 실행하고 브라우저를 엽니다.
chcp 65001 >nul
cd /d "%~dp0"
python tools\serve_web.py %*
if errorlevel 1 pause
