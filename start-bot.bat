@echo off
REM ============================================================
REM  Aletheion Omega-Shell — auto-start on login  (v4.4)
REM  Asks before launching anything, stages, then asks again
REM  before launching the bot.
REM
REM  Save this file as:  C:\Users\alex\glyphic-bot\start-bot.bat
REM  Test it by double-clicking it (close the bot's PowerShell
REM  window first, so you don't run two bots at once).
REM  Task Scheduler needs no change — same file, same task.
REM  At logon the window now waits for your answer instead of
REM  launching straight away.
REM
REM  If AnythingLLM is installed somewhere else, change the path
REM  in the ANYTHINGLLM_EXE line below. To find it: right-click the
REM  AnythingLLM shortcut -> Properties -> Target.
REM
REM  v2: AnythingLLM is launched detached (PowerShell Start-Process)
REM  so its backend logs no longer flood this window.
REM  v3: the readiness check now hits /api/ping (AnythingLLM's real
REM  health endpoint — returns {"online":true} with no API key, only
REM  once fully initialised) instead of /api/v1/system, which needs
REM  the API key and so never answered; and the wait is 180s, since
REM  a cold boot loads the model and can take minutes.
REM  v4: staging gate — AnythingLLM is started and waited on, the
REM  bot and map are checked, then the script stops and asks
REM  "The Glyphic Cybermancy System is primed. Engage?" before
REM  bot.py runs. Say No to slot in an update first, then re-run
REM  this script when ready.
REM  v4.1: the ping check now uses curl.exe against 127.0.0.1
REM  instead of PowerShell Invoke-WebRequest against localhost.
REM  The PowerShell check timed out every time — Invoke-WebRequest
REM  honours the system proxy (proxy auto-detect can stall each
REM  call past its timeout) and localhost can resolve to IPv6
REM  while the server listens on IPv4. curl skips the proxy and
REM  127.0.0.1 skips the resolution question. The bot itself was
REM  never affected: Python ignores the system proxy.
REM  v4.3: AnythingLLM launches with its own hidden console
REM  (Start-Process -WindowStyle Hidden) so its backend logs
REM  no longer flood this window. The app window itself still
REM  shows normally; only the inherited console is suppressed.
REM  v4.2: confirmation first — the script asks "Prime the
REM  Glyphic Cybermancy System?" before launching AnythingLLM
REM  or anything else. Say No and nothing starts at all.
REM  Forge Neo is NOT started here (Alistair's ruling 2026-12-14):
REM  the bot lazy-starts it on ?dream/?sigil and shuts it down
REM  after an idle period, so it holds no VRAM the rest of the time.
REM ============================================================
set "BOT_DIR=C:\Users\alex\glyphic-bot"
set "ANYTHINGLLM_EXE=%LOCALAPPDATA%\Programs\AnythingLLM\AnythingLLM.exe"
cd /d "%BOT_DIR%"

REM --- 0. Confirmation first — nothing launches until you say yes. ---
choice /C YN /M "Prime the Glyphic Cybermancy System"
if %ERRORLEVEL% EQU 2 goto STANDDOWN_EARLY
echo.

REM --- 1. Start AnythingLLM if it is not already running. ---
tasklist /FI "IMAGENAME eq AnythingLLM.exe" 2>NUL | find /I "AnythingLLM.exe" >NUL
if %ERRORLEVEL% EQU 0 (
    echo AnythingLLM is already running.
) else (
    if exist "%ANYTHINGLLM_EXE%" (
        echo Starting AnythingLLM...
        powershell -NoProfile -Command "Start-Process -FilePath '%ANYTHINGLLM_EXE%' -WindowStyle Hidden" >NUL 2>&1
    ) else (
        echo WARNING: AnythingLLM not found at %ANYTHINGLLM_EXE%
        echo Continuing anyway - start AnythingLLM by hand and the bot
        echo will reach it once it is up.
    )
)

REM --- 2. Wait for AnythingLLM to answer on 127.0.0.1:3001 (max ~180s). ---
echo Waiting for AnythingLLM on 127.0.0.1:3001...
set "ALLM=ready"
set /a WAITED=0
:WAITLOOP
curl.exe -s -f -m 2 http://127.0.0.1:3001/api/ping >NUL 2>&1
if %ERRORLEVEL% EQU 0 goto READY
set /a WAITED+=2
if %WAITED% GEQ 180 goto TIMEOUT
timeout /t 2 /nobreak >NUL
goto WAITLOOP
:TIMEOUT
set "ALLM=not answering after 180s"
echo AnythingLLM did not answer after 180s - continuing to the gate anyway.
:READY

REM --- 3. Stage check: bot version, venv python, glyph map. ---
set "BOTVER=?"
if exist bot.py (
    for /f %%a in ('powershell -NoProfile -Command "(Get-Content bot.py | Select-String -Pattern '^__version__' | Select-Object -First 1).Line -replace '[^0-9.]',''"') do set "BOTVER=%%a"
)
if exist ".\.venv\Scripts\python.exe" (
    set "VENV=ok"
) else (
    set "VENV=NOT FOUND"
)
if exist "cybermancy\glyphs\glyph_map.json" (
    set "MAP=present"
) else (
    set "MAP=NOT FOUND"
)

echo.
echo Staged:
echo   AnythingLLM: %ALLM%
echo   Bot:         bot.py v%BOTVER%  (venv python: %VENV%)
echo   Map:         cybermancy\glyphs\glyph_map.json %MAP%
echo.

REM --- 4. The gate. ---
choice /C YN /M "The Glyphic Cybermancy System is primed. Engage"
if %ERRORLEVEL% EQU 2 goto STANDDOWN

REM --- 5. Launch the bot in its venv, from its own folder. ---
echo Engaging...
set GCS_BAT_SUPERVISED=1
:RUN_BOT
".\.venv\Scripts\python.exe" bot.py
REM Exit 42 = ?restart: relaunch in this same window.
if %ERRORLEVEL% EQU 42 goto RUN_BOT
REM Exit 0 = ?shutdown: clean stop, close the window.
if %ERRORLEVEL% EQU 0 goto :EOF
REM Anything else (crash or Ctrl+C): keep the window open so the
REM error stays visible instead of the window vanishing.
echo.
echo The bot stopped. Press any key to close this window.
pause >NUL
goto :EOF

:STANDDOWN
echo.
echo Standing down. AnythingLLM stays running.
echo Slot in your update, then re-run this script when ready.
pause
goto :EOF

:STANDDOWN_EARLY
echo.
echo Standing down. Nothing was launched.
pause
