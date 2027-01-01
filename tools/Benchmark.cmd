@echo off
setlocal
cd /d "%~dp0"
echo Parallax Protocol   /   1440p Cinematic
echo Running one replay. Settings and saves stay untouched.
echo.
set "run=Benchmark-%RANDOM%-%RANDOM%.tmp"
start "" /wait "%~dp0Parallax Protocol.exe" --windowed --borderless --resolution 2560x1440 --rendering-driver d3d12 --audio-driver Dummy --disable-vsync --log-file "%~dp0Benchmark.log" --quit-after 12000 -- --benchmark --audio-test --report "%~dp0%run%"
if errorlevel 1 goto failed
if not exist "%run%" goto failed
move /Y "%run%" "Benchmark 1440p.txt" >nul
if errorlevel 1 goto failed
echo.
type "Benchmark 1440p.txt"
echo.
echo Results saved beside the game in "Benchmark 1440p.txt".
pause
exit /b 0
:failed
echo Could not finish the replay. See Benchmark.log beside the game.
pause
exit /b 1
