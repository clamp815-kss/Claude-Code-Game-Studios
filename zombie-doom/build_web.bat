@echo off
rem Godot 4.6 으로 HTML5(Web) 빌드를 build\web 에 만듭니다.
rem GODOT 환경 변수로 Godot 실행 파일 경로를 바꿀 수 있습니다.
chcp 65001 >nul
cd /d "%~dp0"
if "%GODOT%"=="" set "GODOT=godot"
if not exist build\web mkdir build\web
"%GODOT%" --headless --path . --export-release "Web" build/web/index.html
if errorlevel 1 (echo 빌드 실패 & pause & exit /b 1)
echo 빌드 완료: build\web\index.html  ^(실행: play_web.bat^)
