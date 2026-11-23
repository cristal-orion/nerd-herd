@echo off
setlocal DisableDelayedExpansion
REM Non usa Node, npm o Codex installati sul PC.
set "NODE_DIR="
set "MULTIPLE="
for /d %%D in ("%~dp0bin\win\node-v*-win-x64") do (
    if defined NODE_DIR set "MULTIPLE=1"
    set "NODE_DIR=%%D"
)
if defined MULTIPLE goto missing
if not defined NODE_DIR goto missing
if not exist "%NODE_DIR%\node.exe" goto missing
"%NODE_DIR%\node.exe" "%~dp0app\launcher.mjs" %*
set "RESULT=%ERRORLEVEL%"
if not "%RESULT%"=="0" pause
exit /b %RESULT%
:missing
echo ERRORE: serve una sola versione di Node portabile in bin\win\.
echo Prepara il drive da Linux con: bash setup.sh --prova ./prova-drive
pause
exit /b 1
