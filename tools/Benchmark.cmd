@echo off
setlocal
cd /d "%~dp0"
echo Parallax Protocol   /   1080p benchmark
echo.
echo Six co-op fights and a separate late solo wave.
echo Direct3D 12, uncapped, V-Sync off. Your saves and settings stay untouched.
echo Close the game first and let the whole replay finish.
echo.
echo [B] Balanced    [E] Economy    [C] Cinematic
echo [F] Balanced with FSR 85%%     [G] Balanced with FSR 70%%
choice /C BECFGQ /N /M "Choose a mode or press [Q] to quit.   "
if errorlevel 6 exit /b 0
set "answer=%errorlevel%"
set "preset=1"
set "label=Balanced"
set "scale="
if "%answer%"=="2" set "preset=0"
if "%answer%"=="2" set "label=Economy"
if "%answer%"=="3" set "preset=2"
if "%answer%"=="3" set "label=Cinematic"
if "%answer%"=="4" set "label=Balanced FSR 85"
if "%answer%"=="4" set "scale=--fsr 85"
if "%answer%"=="5" set "label=Balanced FSR 70"
if "%answer%"=="5" set "scale=--fsr 70"
set "result=1080p %label%.txt"
set "run=Benchmark-%RANDOM%-%RANDOM%.tmp"
echo Running %label%...
start "" /wait "%~dp0Parallax Protocol.exe" --windowed --borderless --resolution 1920x1080 --rendering-driver d3d12 --audio-driver Dummy --disable-vsync --log-file "%~dp0Benchmark.log" --script "%~dp0Benchmark.gd" --quit-after 12000 -- %preset% 420 all --loop --audio-test --native1080 --duo %scale% --report "%~dp0%run%"
if errorlevel 1 goto failed
if not exist "%run%" goto failed
move /Y "%run%" "%result%" >nul
if errorlevel 1 goto failed
echo.
type "%result%"
echo.
echo Results saved beside the game in "%result%".
pause
exit /b 0
:failed
echo Could not finish the replay. See Benchmark.log beside the game.
pause
exit /b 1
