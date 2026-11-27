@echo off
cd /d "%~dp0"
if not exist build\classes mkdir build\classes
if not exist dist mkdir dist
javac --release 21 -encoding UTF-8 -d build\classes src\main\java\*.java
if errorlevel 1 exit /b 1
xcopy /E /I /Y src\main\resources build\classes >nul
if errorlevel 1 exit /b 1
jar --create --file dist\app.jar --main-class Main -C build\classes .
