@echo off
chcp 65001 >nul
title BudaOS 10 — Baixar Windows 10 Oficial + Gerar ISO Bootavel Automaticamente
net session >nul 2>&1
if %errorLevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

cls
echo ============================================================================
echo   BUDA OS 10 — DOWNLOAD AUTOMATICO DO WINDOWS 10 + GERACAO DA ISO
echo   Baixa a ISO oficial direto da Microsoft, injeta os 5 Wallpapers e o
echo   BudaShield Zero-Trust e entrega a ISO pronta na sua Area de Trabalho!
echo ============================================================================
echo.
echo Escolha a Edicao:
echo   [1] Nano         (~510 MB RAM - Competitivo Extremo)
echo   [2] Lite         (~580 MB RAM - Notebooks e PCs Fracos)
echo   [3] Nirvana      (~660 MB RAM - Edicao Principal Completa)
echo   [4] FortressMax  (Blindagem Militar + USB Storage Lock)
echo.
set /p ED_OPT="Opcao [Padrao=3 Nirvana]: "
set EDITION=Nirvana
if "%ED_OPT%"=="1" set EDITION=Nano
if "%ED_OPT%"=="2" set EDITION=Lite
if "%ED_OPT%"=="3" set EDITION=Nirvana
if "%ED_OPT%"=="4" set EDITION=FortressMax

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0iso-builder\Download-And-Build-Windows-ISO.ps1" -EditionProfile %EDITION% -OutputIso "%USERPROFILE%\Desktop\BudaOS_10_%EDITION%_Win10_Bootable_x64.iso" -CompressToESD $true
echo.
pause
