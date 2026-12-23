@echo off
rem Vertt SSociety direto do checkout (sem instalar): vertt.cmd open | chat | ask "..." | doctor
setlocal
set "PYTHONPATH=%~dp0;%PYTHONPATH%"
where py >nul 2>nul
if %ERRORLEVEL%==0 (
  py -3 -X utf8 -m vertt %*
) else (
  python -X utf8 -m vertt %*
)
exit /b %ERRORLEVEL%
