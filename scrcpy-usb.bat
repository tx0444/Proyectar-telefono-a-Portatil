@echo off
REM ============================================================
REM  scrcpy-usb.bat - Atajo para conectar scrcpy por USB.
REM  La logica real vive en scrcpy-usb.ps1 (mismo directorio).
REM ============================================================
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scrcpy-usb.ps1" %*
