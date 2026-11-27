@echo off
cd /d "%~dp0"
call build.bat
if errorlevel 1 exit /b 1
if not exist build\test mkdir build\test
javac --release 21 -encoding UTF-8 -cp build\classes -d build\test src\test\java\SmokeTest.java
if errorlevel 1 exit /b 1
java -cp "build\classes;build\test" SmokeTest
