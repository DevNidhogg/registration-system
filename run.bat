@echo off
cd /d "%~dp0"
where java >nul 2>&1
if errorlevel 1 (echo Install Java 21 or later and add it to PATH. & pause & exit /b 1)
echo Open http://127.0.0.1:8782 in your browser.
java -jar dist\app.jar
pause
