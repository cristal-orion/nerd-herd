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

REM ── la chiavetta è scrivibile? ──
echo prova> "%USB%\temp\.prova" 2>nul
if not exist "%USB%\temp\.prova" (
    echo ATTENZIONE: la chiavetta sembra in sola lettura.
    echo Credenziali e rapporti non potranno essere salvati.
    echo.
) else (
    del "%USB%\temp\.prova" 2>nul
)

:menu
cls
echo.
echo   ###  NERD HERD  ###   assistenza PC su chiavetta
echo.
for /f "tokens=2 delims==" %%A in ('wmic os get Caption /value 2^>nul ^| find "="') do set "OSNAME=%%A"
if defined OSNAME echo   Sistema:   %OSNAME%
echo   Chiavetta: %USB%
if "%ANTHROPIC_API_KEY%"=="YOUR_KEY_HERE" echo   Nessuna chiave API: al primo avvio si fa il login dal browser.
if not defined ANTHROPIC_API_KEY echo   Nessuna chiave API: al primo avvio si fa il login dal browser.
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

if "%scelta%"=="1" (
    claude "Usa la skill diagnosi: sono al PC di un cliente, fai la scheda della macchina e dimmi da dove partire."
    goto menu
)
if "%scelta%"=="2" ( claude & goto menu )
if "%scelta%"=="3" (
    claude "Usa la skill rapporto e prepara il documento per il cliente con quello che abbiamo trovato e fatto."
    goto menu
)
if "%scelta%"=="4" ( codex & goto menu )
if "%scelta%"=="5" (
    echo   (scrivi 'exit' per tornare qui^)
    cmd /k "cd /d %USB%"
    goto menu
)
if "%scelta%"=="6" (
    echo.
    echo   Procedure disponibili (config\.claude\skills\):
    for /d %%S in ("%USB%\config\.claude\skills\*") do echo     %%~nxS
    echo.
    echo   Sono file di testo: leggili e correggili come vuoi.
    echo.
    pause
    goto menu
)
if "%scelta%"=="0" goto fine
if /i "%scelta%"=="q" goto fine
echo   scelta non valida
timeout /t 1 >nul
goto menu

:fine
echo.
echo   Riprendi la chiavetta prima di andare via.
echo.
timeout /t 3 >nul
