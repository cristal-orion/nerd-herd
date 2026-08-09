@echo off
setlocal EnableDelayedExpansion

REM ── Nerd Herd — lanciatore Windows ──
REM Tutto (PATH, config, cache, temporanei, token) punta alla chiavetta: nel
REM profilo utente del cliente non resta niente.

set "USB=%~dp0"
if "%USB:~-1%"=="\" set "USB=%USB:~0,-1%"

REM ── Node.js portabile (versione trovata da sola) ──
set "NODE_DIR="
for /d %%D in ("%USB%\bin\win\node-v*-win-x64") do set "NODE_DIR=%%D"
if not defined NODE_DIR (
    echo ERRORE: Node.js non trovato in bin\win\
    echo Prepara la chiavetta da Linux con:  bash setup.sh /percorso/chiavetta
    pause
    exit /b 1
)
set "PATH=%NODE_DIR%;%PATH%"

REM ── gli agenti sul PATH ──
set "PATH=%USB%\tools\win\claude-code\node_modules\.bin;%PATH%"
set "PATH=%USB%\tools\win\codex\node_modules\.bin;%PATH%"

REM ── chiavi API (facoltative: con OAuth non servono) ──
if exist "%USB%\config\env.bat" call "%USB%\config\env.bat"

REM ── configurazione e credenziali sulla chiavetta ──
set "CLAUDE_CONFIG_DIR=%USB%\config\.claude"
REM senza CODEX_HOME il token di codex finisce in %USERPROFILE%\.codex del cliente
set "CODEX_HOME=%USB%\config\.codex"
set "XDG_CONFIG_HOME=%USB%\config"

REM ── temporanei, cache e profilo utente ridiretti sulla chiavetta ──
set "APPDATA=%USB%\temp\appdata"
set "LOCALAPPDATA=%USB%\temp\localappdata"
set "TEMP=%USB%\temp"
set "TMP=%USB%\temp"
set "NPM_CONFIG_CACHE=%USB%\temp\npm-cache"
set "NODE_COMPILE_CACHE=%USB%\temp\node-cache"

for %%D in (appdata localappdata npm-cache node-cache rapporti) do (
    if not exist "%USB%\temp\%%D" mkdir "%USB%\temp\%%D" 2>nul
)
if not exist "%USB%\config\.codex" mkdir "%USB%\config\.codex" 2>nul

REM ── benvenuto: una volta sola, non a ogni giro di menu ──
REM cmd.exe accetta il ridimensionamento (serve per un disegno di 39 righe);
REM Windows Terminal lo ignora e al massimo il disegno scorre: innocuo.
mode con: cols=90 lines=48 >nul 2>&1
cls
if exist "%USB%\banner.txt" (
    type "%USB%\banner.txt"
) else (
    echo.
    echo   == NERD HERD ==  assistenza PC su chiavetta
    echo.
)

REM sistema operativo: PowerShell, non wmic (rimosso dai Windows 11 recenti)
set "OSNAME="
for /f "delims=" %%A in ('powershell -NoProfile -Command "(Get-CimInstance Win32_OperatingSystem).Caption" 2^>nul') do set "OSNAME=%%A"
if defined OSNAME echo   Sistema:   %OSNAME%
echo   Chiavetta: %USB%

REM ── la chiavetta è scrivibile? ──
echo prova> "%USB%\temp\.prova" 2>nul
if not exist "%USB%\temp\.prova" (
    echo.
    echo   ATTENZIONE: la chiavetta sembra in sola lettura.
    echo   Credenziali e rapporti non potranno essere salvati.
) else (
    del "%USB%\temp\.prova" 2>nul
)

if "%ANTHROPIC_API_KEY%"=="YOUR_KEY_HERE" echo   Nessuna chiave API: al primo avvio si fa il login dal browser.
if not defined ANTHROPIC_API_KEY echo   Nessuna chiave API: al primo avvio si fa il login dal browser.

:menu
echo.
echo   1^) Diagnosi guidata      parte dalla scheda della macchina e smista
echo   2^) Chat libera           l'agente, senza istruzioni iniziali
echo   3^) Rapporto per il cliente
echo   4^) Codex (abbonamento ChatGPT)
echo   5^) Prompt dei comandi    per chi sa gia' cosa vuole
echo   6^) Cosa sa fare          elenco delle procedure
echo   0^) Esci
echo.
set "scelta="
set /p "scelta=  scelta> "

if "%scelta%"=="1" goto diagnosi
if "%scelta%"=="2" goto chat
if "%scelta%"=="3" goto rapporto
if "%scelta%"=="4" goto codex
if "%scelta%"=="5" goto shell
if "%scelta%"=="6" goto procedure
if "%scelta%"=="0" goto fine
if /i "%scelta%"=="q" goto fine
echo   scelta non valida
goto menu

:diagnosi
claude "Usa la skill diagnosi: sono al PC di un cliente, fai la scheda della macchina e dimmi da dove partire."
goto menu

:chat
claude
goto menu

:rapporto
claude "Usa la skill rapporto e prepara il documento per il cliente con quello che abbiamo trovato e fatto."
goto menu

:codex
codex
goto menu

:shell
echo   (scrivi 'exit' per tornare qui^)
cmd /k "cd /d %USB%"
goto menu

:procedure
echo.
echo   Procedure disponibili (config\.claude\skills\):
for /d %%S in ("%USB%\config\.claude\skills\*") do echo     %%~nxS
echo.
echo   Sono file di testo: leggili e correggili come vuoi.
echo.
pause
goto menu

:fine
echo.
echo   Riprendi la chiavetta prima di andare via.
echo.
timeout /t 3 >nul
